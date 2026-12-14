"use client";

import type { ReactNode } from "react";
import { ExternalLink, ImageIcon, MapPin, Search, Star, type LucideIcon } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { usePlaceOps } from "@/hooks/use-ops-data";
import { formatDate, formatInt, formatMonth, formatShare } from "@/lib/format";
import { GOOGLE_SKU } from "@/lib/labels";
import { googleMapsUrl } from "@/lib/maps";
import type { GoogleSku, MissingPlace, MovedPlace, PlaceOps } from "@/lib/place-types";
import { KpiCard, KpiGrid } from "../kpi-card";
import { PageHeader } from "../page-header";
import { Panel } from "../panel";
import { KpiGridSkeleton, PanelSkeleton } from "../sections";
import { EmptyState, ServiceError } from "../states";

const SKUS = Object.keys(GOOGLE_SKU) as GoogleSku[];

/** One month's calls per SKU; a SKU without calls is 0. */
interface MonthCalls {
  /** `YYYY-MM-01`. */
  month: string;
  calls: Record<GoogleSku, number>;
}

export function PlacesPage() {
  const { data: ops, error } = usePlaceOps();

  return (
    <>
      <PageHeader
        title="Places"
        description="Google bills the Places API per SKU and month; its month starts at midnight US Pacific time on the 1st. Refreshes and photo fills stop at their monthly limit; what people see never does."
        controls={false}
      />
      {error && <ServiceError error={error} />}
      {ops ? (
        <Content ops={ops} />
      ) : (
        <>
          <KpiGridSkeleton count={4} />
          <PanelSkeleton />
        </>
      )}
    </>
  );
}

/** This month first, then the months before it that have calls. */
function monthsOf({ month, usage }: PlaceOps["stats"]): MonthCalls[] {
  const byMonth = new Map<string, MonthCalls>();
  const monthOf = (key: string) => {
    let row = byMonth.get(key);
    if (!row) {
      row = { month: key, calls: Object.fromEntries(SKUS.map((sku) => [sku, 0])) as Record<GoogleSku, number> };
      byMonth.set(key, row);
    }
    return row;
  };
  monthOf(month);
  for (const { month: key, sku, calls } of usage) monthOf(key).calls[sku] = calls;
  return [...byMonth.values()].sort((a, b) => b.month.localeCompare(a.month));
}

function Content({ ops }: { ops: PlaceOps }) {
  const { missing, moved } = ops.stats;
  const months = monthsOf(ops.stats);
  const [current] = months as [MonthCalls, ...MonthCalls[]];
  /** Oldest to newest, for a sparkline. */
  const trend = (count: (calls: MonthCalls["calls"]) => number) => months.map((row) => count(row.calls)).reverse();
  const searches = (calls: MonthCalls["calls"]) => calls.text_search_pro + calls.nearby_search_pro;

  return (
    <>
      <KpiGrid>
        <LimitKpi icon={MapPin} sku="place_details_pro" used={current.calls.place_details_pro} limit={ops.limits.place_details_pro} spark={trend((calls) => calls.place_details_pro)} />
        <LimitKpi
          icon={Star}
          sku="place_details_enterprise"
          used={current.calls.place_details_enterprise}
          limit={ops.limits.place_details_enterprise}
          spark={trend((calls) => calls.place_details_enterprise)}
        />
        <LimitKpi icon={ImageIcon} sku="place_details_photos" used={current.calls.place_details_photos} limit={ops.limits.place_details_photos} spark={trend((calls) => calls.place_details_photos)} />
        <KpiCard icon={Search} label="Searches this month" value={formatInt(searches(current.calls))} detail="Recognition's matching; never stopped" spark={trend(searches)} />
      </KpiGrid>

      <Panel title="Calls per month" description="One line per SKU, as Google's bill has them">
        <UsageTable months={months} limits={ops.limits} />
      </Panel>

      <div className="grid items-start gap-4 lg:grid-cols-2 lg:gap-6">
        <Panel title="Missing from Google" description={listDescription(missing.items.length, missing.total)}>
          <MissingTable places={missing.items} />
        </Panel>
        <Panel title="Moved" description={listDescription(moved.items.length, moved.total)}>
          <MovedTable places={moved.items} />
        </Panel>
      </div>
    </>
  );
}

/** This month's calls of a SKU over its monthly limit, with the share used. */
function LimitKpi({ icon, sku, used, limit = 0, spark }: { icon: LucideIcon; sku: GoogleSku; used: number; limit?: number; spark: number[] }) {
  return (
    <KpiCard
      icon={icon}
      label={`${GOOGLE_SKU[sku].label} this month`}
      value={
        <>
          {formatInt(used)}
          <span className="text-muted-foreground"> / {formatInt(limit)}</span>
        </>
      }
      detail={limit === 0 ? "Off: the limit is 0" : used >= limit ? "Limit reached; resumes on the 1st" : `${formatShare(used, limit)} of the monthly limit`}
      spark={spark}
    />
  );
}

/** SKUs down, months across (this month first), then the monthly limit. */
function UsageTable({ months, limits }: { months: MonthCalls[]; limits: PlaceOps["limits"] }) {
  return (
    <Table>
      <TableHeader>
        <TableRow>
          <TableHead>SKU</TableHead>
          {months.map(({ month }) => (
            <TableHead key={month} className="text-right whitespace-nowrap">
              {formatMonth(month)}
            </TableHead>
          ))}
          <TableHead className="text-right">Limit</TableHead>
        </TableRow>
      </TableHeader>
      <TableBody>
        {SKUS.map((sku) => {
          const limit = limits[sku];
          return (
            <TableRow key={sku}>
              <TableCell>
                <div className="text-body">{GOOGLE_SKU[sku].label}</div>
                <div className="text-muted-foreground">
                  {GOOGLE_SKU[sku].sku} · {GOOGLE_SKU[sku].use}
                </div>
              </TableCell>
              {months.map(({ month, calls }) => (
                <TableCell key={month} className="text-right tabular-nums">
                  {formatInt(calls[sku])}
                </TableCell>
              ))}
              <TableCell className="text-right whitespace-nowrap tabular-nums text-muted-foreground">
                {limit === undefined ? "None" : limit === 0 ? "Off" : formatInt(limit)}
              </TableCell>
            </TableRow>
          );
        })}
      </TableBody>
    </Table>
  );
}

/** How many there are and how the list is ordered and cut; nothing while it is empty. */
function listDescription(shown: number, total: number) {
  if (total === 0) return undefined;
  if (total > shown) return `The ${formatInt(shown)} most saved of ${formatInt(total)}`;
  return `${formatInt(total)} ${total === 1 ? "place" : "places"}, most saved first`;
}

function MapsLink({ name, googlePlaceId, children }: { name: string; googlePlaceId: string; children: ReactNode }) {
  return (
    <Button asChild variant="link" size="sm" className="h-auto max-w-full justify-start p-0">
      <a href={googleMapsUrl(name, googlePlaceId)} target="_blank" rel="noreferrer">
        <span className="truncate">{children}</span>
        <ExternalLink aria-hidden />
      </a>
    </Button>
  );
}

function MissingTable({ places }: { places: MissingPlace[] }) {
  if (places.length === 0) {
    return <EmptyState title="Nothing missing" description="Places Google answers NOT_FOUND for appear here." />;
  }

  return (
    <Table>
      <TableHeader>
        <TableRow>
          <TableHead>Place</TableHead>
          <TableHead>Since</TableHead>
          <TableHead className="text-right">Saves</TableHead>
        </TableRow>
      </TableHeader>
      <TableBody>
        {places.map((place) => (
          <TableRow key={place.id}>
            <TableCell className="max-w-64">
              <MapsLink name={place.name} googlePlaceId={place.google_place_id}>
                {place.name}
              </MapsLink>
            </TableCell>
            <TableCell className="whitespace-nowrap tabular-nums">{formatDate(place.missing_since)}</TableCell>
            <TableCell className="text-right tabular-nums">{formatInt(place.saves)}</TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}

function MovedTable({ places }: { places: MovedPlace[] }) {
  if (places.length === 0) {
    return <EmptyState title="Nothing moved" description="Places Google moves to a new place id appear here." />;
  }

  return (
    <Table>
      <TableHeader>
        <TableRow>
          <TableHead>Place</TableHead>
          <TableHead>Now at</TableHead>
          <TableHead className="text-right">Saves</TableHead>
        </TableRow>
      </TableHeader>
      <TableBody>
        {places.map((place) => (
          <TableRow key={place.id}>
            <TableCell className="max-w-64">
              <MapsLink name={place.name} googlePlaceId={place.google_place_id}>
                {place.name}
              </MapsLink>
            </TableCell>
            <TableCell className="whitespace-nowrap">
              <MapsLink name={place.name} googlePlaceId={place.moved_to}>
                New place
              </MapsLink>
            </TableCell>
            <TableCell className="text-right tabular-nums">{formatInt(place.saves)}</TableCell>
          </TableRow>
        ))}
      </TableBody>
    </Table>
  );
}

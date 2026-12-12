"use client";

import type { ReactNode } from "react";
import { ArrowRightLeft, ExternalLink, MapPin, SearchX, Star, type LucideIcon } from "lucide-react";
import { Button } from "@/components/ui/button";
import { Table, TableBody, TableCell, TableHead, TableHeader, TableRow } from "@/components/ui/table";
import { usePlaceOps } from "@/hooks/use-ops-data";
import { formatDate, formatInt, formatShare } from "@/lib/format";
import { googleMapsUrl } from "@/lib/maps";
import type { MissingPlace, MovedPlace, PlaceOps } from "@/lib/place-types";
import { StackedBarChart } from "../charts/stacked-bar-chart";
import { KpiCard, KpiGrid } from "../kpi-card";
import { PageHeader } from "../page-header";
import { Panel } from "../panel";
import { KpiGridSkeleton, PanelSkeleton } from "../sections";
import { EmptyState, ServiceError } from "../states";

const refreshConfig = {
  basics: { label: "Basics", color: "var(--chart-1)" },
  details: { label: "Details", color: "var(--chart-2)" },
};

export function PlacesPage() {
  const { data: ops, error } = usePlaceOps();

  return (
    <>
      <PageHeader
        title="Places"
        description="A place's Google data is refreshed when someone looks at it: basics for the places a page shows, details for the place screen. Each has a daily budget; days are UTC."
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

function Content({ ops }: { ops: PlaceOps }) {
  const { today, series, missing, moved } = ops.stats;

  return (
    <>
      <KpiGrid>
        <BudgetKpi icon={MapPin} label="Basics today" used={today.basics} budget={ops.budgets.basics} spark={series.map((day) => day.basics)} />
        <BudgetKpi icon={Star} label="Details today" used={today.details} budget={ops.budgets.details} spark={series.map((day) => day.details)} />
        <KpiCard icon={SearchX} label="Missing from Google" value={formatInt(missing.total)} detail="Google is asked again after 30 days" />
        <KpiCard icon={ArrowRightLeft} label="Moved" value={formatInt(moved.total)} detail="Google gave the venue a new place id" />
      </KpiGrid>

      <Panel title="Refreshes per day" description="A tier stops at its budget until the next UTC day">
        <StackedBarChart bucket="day" config={refreshConfig} keys={["basics", "details"] as const} data={series} />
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

/** Today's refreshes over the tier's budget, with the share used. */
function BudgetKpi({ icon, label, used, budget, spark }: { icon: LucideIcon; label: string; used: number; budget: number; spark: number[] }) {
  return (
    <KpiCard
      icon={icon}
      label={label}
      value={
        <>
          {formatInt(used)}
          <span className="text-muted-foreground"> / {formatInt(budget)}</span>
        </>
      }
      detail={budget === 0 ? "Off: the daily budget is 0" : used >= budget ? "Budget reached; resumes tomorrow" : `${formatShare(used, budget)} of the daily budget`}
      spark={spark}
    />
  );
}

/** How the list is ordered and cut; nothing while it is empty. */
function listDescription(shown: number, total: number) {
  if (shown === 0) return undefined;
  return total > shown ? `The ${formatInt(shown)} most saved of ${formatInt(total)}` : "Most saved first";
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

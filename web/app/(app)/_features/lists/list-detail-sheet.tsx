"use client";

import * as React from "react";
import { Ellipsis } from "lucide-react";
import { PlainBarButton } from "@/lib/discovery/components/NavigationBar";
import { useCopy, useT } from "@/lib/i18n/provider";
import { useLists, usePlaces } from "@/lib/stashh/queries";
import type { ListSummary } from "@/lib/stashh/types";
import { PlaceGridScreen } from "../category/category-sheet";
import { QuietNote, SheetBody } from "../shell/sheet-parts";
import { useSheetNav } from "../shell/sheet-state";
import { listCopy } from "./copy";
import { useListOnMap } from "./use-list-on-map";

/** One list, as a category's page is: its places, filterable, under its description, Edit in the bar — and the map shows only them while it is open. */
export function ListDetailSheet({ listId }: { listId: string }) {
  const t = useT();
  const lists = useLists();
  const list = lists.data?.find((l) => l.id === listId);
  useListOnMap(listId);

  if (!list) {
    return lists.data ? (
      <SheetBody>
        <QuietNote>{t.errors.notFound}</QuietNote>
      </SheetBody>
    ) : null;
  }
  return <ListDetail list={list} />;
}

function ListDetail({ list }: { list: ListSummary }) {
  const copy = useCopy(listCopy);
  const { open } = useSheetNav();
  const places = usePlaces().data;
  const inList = React.useMemo(() => (places ? places.filter((p) => p.list_ids.includes(list.id)) : null), [places, list.id]);
  return (
    <PlaceGridScreen
      title={list.title}
      action={<PlainBarButton icon={Ellipsis} size={20} label={copy.edit} edge="end" onClick={() => open({ name: "editlist", listId: list.id })} />}
      description={list.description ?? undefined}
      places={inList}
      empty={copy.empty}
      entry="list"
    />
  );
}

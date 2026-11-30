"use client";

import * as React from "react";
import { useCopy, useT } from "@/lib/i18n/provider";
import { useUpdateList } from "@/lib/stashh/mutations";
import { useLists } from "@/lib/stashh/queries";
import { recognizeCopy } from "../recognize/copy";
import { QuietNote, SheetBody } from "../shell/sheet-parts";
import { useCloseScreen } from "../shell/sheet-state";
import { ListForm } from "./list-form";

/** A list's title and description, edited over its page; saving closes back to it. */
export function EditListSheet({ listId }: { listId: string }) {
  const c = useCopy(recognizeCopy);
  const t = useT();
  const close = useCloseScreen();
  const update = useUpdateList();
  const lists = useLists();
  const list = lists.data?.find((l) => l.id === listId);

  if (!list) {
    return lists.data ? (
      <SheetBody>
        <QuietNote>{t.errors.notFound}</QuietNote>
      </SheetBody>
    ) : null;
  }
  return (
    <ListForm
      heading={c.editList.title}
      submitLabel={c.editList.save}
      initial={{ title: list.title, description: list.description ?? "" }}
      pending={update.isPending}
      failed={update.isError}
      onSubmit={(values) => update.mutate({ listId, ...values }, { onSuccess: () => close() })}
    />
  );
}

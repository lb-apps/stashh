"use client";

import * as React from "react";
import { useCopy } from "@/lib/i18n/provider";
import { ListForm } from "../lists/list-form";
import type { ListTarget } from "../shell/sheet-state";
import { recognizeCopy } from "./copy";
import { useFileTarget } from "./use-file-target";

/**
 * A new list: title, optional description. Creating it also files
 * whatever the screen was opened for — one saved place, or nothing (an empty list).
 */
export function NewListSheet({ target }: { target: ListTarget }) {
  const c = useCopy(recognizeCopy);
  const file = useFileTarget(target);
  return (
    <ListForm
      heading={c.newList.title}
      submitLabel={target.kind === "empty" ? c.newList.create : c.newList.createAndSave}
      initial={{ title: "", description: "" }}
      pending={file.pending}
      failed={file.failed}
      onSubmit={(values) => file.intoNew(values)}
    />
  );
}

"use client";

import * as React from "react";
import { Button } from "@/lib/discovery/components/Button";
import { ScreenFooter } from "@/lib/discovery/components/Screen";
import { GhostInput, GhostTextArea } from "@/lib/discovery/components/GhostInput";
import { TEXT_DANGER_STRONG } from "@/lib/discovery/pending-tokens";
import { useCopy, useT } from "@/lib/i18n/provider";
import { recognizeCopy } from "../recognize/copy";
import { FieldCard } from "../recognize/parts";
import { SheetBody, SheetTitle } from "../shell/sheet-parts";

export interface ListValues {
  title: string;
  description: string | null;
}

/**
 * A list's title and optional description, with the button that keeps them —
 * the form both a new list and a list being edited are.
 */
export function ListForm({
  heading,
  submitLabel,
  initial,
  pending,
  failed,
  onSubmit,
}: {
  heading: string;
  submitLabel: string;
  initial: { title: string; description: string };
  pending: boolean;
  failed: boolean;
  onSubmit: (values: ListValues) => void;
}) {
  const c = useCopy(recognizeCopy);
  const t = useT();
  const formId = React.useId();
  const [title, setTitle] = React.useState(initial.title);
  const [description, setDescription] = React.useState(initial.description);

  const submit = (event: React.FormEvent) => {
    event.preventDefault();
    if (!title.trim() || pending) return;
    onSubmit({ title: title.trim(), description: description.trim() || null });
  };

  return (
    <>
      <SheetTitle title={heading} />
      <SheetBody>
        <form id={formId} onSubmit={submit} style={{ display: "flex", flexDirection: "column", gap: "var(--sp-7)", marginTop: "var(--sp-4)" }}>
          <FieldCard label={c.newList.name}>
            <GhostInput size="sm" align="left" value={title} placeholder={c.newList.namePlaceholder} onChange={(e) => setTitle(e.target.value)} />
          </FieldCard>
          <FieldCard label={c.newList.description}>
            <GhostTextArea rows={3} value={description} placeholder={c.newList.optional} onChange={(e) => setDescription(e.target.value)} />
          </FieldCard>
        </form>


        {failed ? (
          <p role="alert" className="ds-caption" style={{ margin: 0, color: TEXT_DANGER_STRONG }}>
            {t.errors.generic}
          </p>
        ) : null}
      </SheetBody>
      <ScreenFooter>
        <Button type="submit" form={formId} variant="primary" size="lg" shape="pill" fullWidth disabled={!title.trim() || pending}>
          {submitLabel}
        </Button>
      </ScreenFooter>
    </>
  );
}

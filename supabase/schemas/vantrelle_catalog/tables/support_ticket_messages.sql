CREATE TABLE "vantrelle_catalog"."support_ticket_messages" (
  "id"             uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "ticket_id"      uuid                     NOT NULL,
  "sender_user_id" uuid,
  "sender_type"    text                     NOT NULL,
  "message"        text                     NOT NULL,
  "created_at"     timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "support_ticket_messages_pkey" PRIMARY KEY (id),
  CONSTRAINT "support_ticket_messages_sender_type_check" CHECK ((sender_type = ANY (ARRAY['customer'::text, 'staff'::text, 'manager'::text, 'admin'::text, 'system'::text]))),
  CONSTRAINT "support_ticket_messages_sender_user_id_fkey" FOREIGN KEY (sender_user_id) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT "support_ticket_messages_ticket_id_fkey" FOREIGN KEY (ticket_id) REFERENCES vantrelle_catalog.support_tickets(id) ON DELETE CASCADE
);

ALTER TABLE "vantrelle_catalog"."support_ticket_messages"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."support_ticket_messages"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX support_ticket_messages_sender_user_id_idx ON vantrelle_catalog.support_ticket_messages USING btree (sender_user_id);

CREATE INDEX support_ticket_messages_ticket_created_idx ON vantrelle_catalog.support_ticket_messages USING btree (ticket_id, created_at);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."support_ticket_messages"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "own ticket or staff read" ON "vantrelle_catalog"."support_ticket_messages"
  FOR SELECT
  TO "authenticated"
  USING ((vantrelle_catalog.is_staff() OR (EXISTS ( SELECT 1
   FROM vantrelle_catalog.support_tickets t
  WHERE ((t.id = support_ticket_messages.ticket_id) AND (t.user_id = ( SELECT auth.uid() AS uid)))))));

CREATE POLICY "post as self" ON "vantrelle_catalog"."support_ticket_messages"
  FOR INSERT
  TO "authenticated"
  WITH
    CHECK
    (((sender_user_id = ( SELECT auth.uid() AS uid)) AND ((vantrelle_catalog.is_staff() AND (sender_type = 'staff'::text)) OR ((sender_type = 'customer'::text) AND (EXISTS ( SELECT
    1
   FROM vantrelle_catalog.support_tickets t
  WHERE ((t.id = support_ticket_messages.ticket_id) AND (t.user_id = ( SELECT auth.uid() AS uid)))))))));

GRANT INSERT ("message") ON TABLE "vantrelle_catalog"."support_ticket_messages" TO "authenticated";

GRANT INSERT ("sender_type") ON TABLE "vantrelle_catalog"."support_ticket_messages" TO "authenticated";

GRANT INSERT ("sender_user_id") ON TABLE "vantrelle_catalog"."support_ticket_messages" TO "authenticated";

GRANT INSERT ("ticket_id") ON TABLE "vantrelle_catalog"."support_ticket_messages" TO "authenticated";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."support_ticket_messages" TO "authenticated";

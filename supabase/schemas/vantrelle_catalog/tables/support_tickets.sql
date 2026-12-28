CREATE TABLE "vantrelle_catalog"."support_tickets" (
  "id"            uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "user_id"       uuid,
  "ticket_number" text                     NOT NULL,
  "subject"       text                     NOT NULL,
  "message"       text                     NOT NULL,
  "category"      text                     NOT NULL DEFAULT 'general'::text,
  "status"        text                     NOT NULL DEFAULT 'open'::text,
  "priority"      text                     NOT NULL DEFAULT 'normal'::text,
  "assigned_to"   uuid,
  "created_at"    timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"    timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "support_tickets_assigned_to_fkey" FOREIGN KEY (assigned_to) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT "support_tickets_category_check"
    CHECK ((category = ANY (ARRAY['general'::text, 'orders'::text, 'delivery'::text, 'returns'::text, 'membership'::text, 'rewards'::text, 'payments'::text, 'technical'::text]))),
  CONSTRAINT "support_tickets_pkey" PRIMARY KEY (id),
  CONSTRAINT "support_tickets_priority_check" CHECK ((priority = ANY (ARRAY['low'::text, 'normal'::text, 'high'::text, 'urgent'::text]))),
  CONSTRAINT "support_tickets_status_check" CHECK ((status = ANY (ARRAY['open'::text, 'in_progress'::text, 'waiting_for_customer'::text, 'resolved'::text, 'closed'::text]))),
  CONSTRAINT "support_tickets_ticket_number_key" UNIQUE (ticket_number),
  CONSTRAINT "support_tickets_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL
);

ALTER TABLE "vantrelle_catalog"."support_tickets"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."support_tickets"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX support_tickets_assigned_to_idx ON vantrelle_catalog.support_tickets USING btree (assigned_to);

CREATE INDEX support_tickets_status_created_idx ON vantrelle_catalog.support_tickets USING btree (status, created_at DESC);

CREATE INDEX support_tickets_user_created_idx ON vantrelle_catalog.support_tickets USING btree (user_id, created_at DESC);

CREATE TRIGGER guard_staff_update
  BEFORE UPDATE ON vantrelle_catalog.support_tickets
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.guard_staff_update('status', 'priority', 'category', 'assigned_to');

CREATE TRIGGER notify_support_ticket_changes
  AFTER INSERT OR UPDATE OF status, assigned_to ON vantrelle_catalog.support_tickets
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.notify_support_ticket_changes();

CREATE POLICY "admin delete" ON "vantrelle_catalog"."support_tickets"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "open own" ON "vantrelle_catalog"."support_tickets"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_staff()));

CREATE POLICY "own or staff read" ON "vantrelle_catalog"."support_tickets"
  FOR SELECT
  TO "authenticated"
  USING (((user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_staff()));

CREATE POLICY "staff update" ON "vantrelle_catalog"."support_tickets"
  FOR UPDATE
  TO "authenticated"
  USING (vantrelle_catalog.is_staff())
  WITH CHECK (vantrelle_catalog.is_staff());

GRANT INSERT ("category") ON TABLE "vantrelle_catalog"."support_tickets" TO "authenticated";

GRANT INSERT ("message") ON TABLE "vantrelle_catalog"."support_tickets" TO "authenticated";

GRANT INSERT ("subject") ON TABLE "vantrelle_catalog"."support_tickets" TO "authenticated";

GRANT INSERT ("ticket_number") ON TABLE "vantrelle_catalog"."support_tickets" TO "authenticated";

GRANT INSERT ("user_id") ON TABLE "vantrelle_catalog"."support_tickets" TO "authenticated";

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."support_tickets" TO "authenticated";

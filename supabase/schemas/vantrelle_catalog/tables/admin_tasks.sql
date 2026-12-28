CREATE TABLE "vantrelle_catalog"."admin_tasks" (
  "id"           uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "title"        text                     NOT NULL,
  "description"  text,
  "status"       text                     NOT NULL DEFAULT 'open'::text,
  "priority"     text                     NOT NULL DEFAULT 'normal'::text,
  "assigned_to"  uuid,
  "due_at"       timestamp with time zone,
  "completed_at" timestamp with time zone,
  "created_at"   timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at"   timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "admin_tasks_assigned_to_fkey" FOREIGN KEY (assigned_to) REFERENCES auth.users(id) ON DELETE SET NULL,
  CONSTRAINT "admin_tasks_pkey" PRIMARY KEY (id),
  CONSTRAINT "admin_tasks_priority_check" CHECK ((priority = ANY (ARRAY['low'::text, 'normal'::text, 'high'::text, 'urgent'::text]))),
  CONSTRAINT "admin_tasks_status_check" CHECK ((status = ANY (ARRAY['open'::text, 'in_progress'::text, 'blocked'::text, 'completed'::text, 'cancelled'::text])))
);

ALTER TABLE "vantrelle_catalog"."admin_tasks"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."admin_tasks"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX admin_tasks_assigned_to_idx ON vantrelle_catalog.admin_tasks USING btree (assigned_to);

CREATE INDEX admin_tasks_status_due_idx ON vantrelle_catalog.admin_tasks USING btree (status, due_at);

CREATE TRIGGER guard_staff_update
  BEFORE UPDATE ON vantrelle_catalog.admin_tasks
  FOR EACH ROW
  EXECUTE FUNCTION vantrelle_catalog.guard_staff_update('status', 'completed_at', 'updated_at');

CREATE POLICY "admin delete" ON "vantrelle_catalog"."admin_tasks"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "assignee or manager update" ON "vantrelle_catalog"."admin_tasks"
  FOR UPDATE
  TO "authenticated"
  USING ((vantrelle_catalog.is_manager() OR (vantrelle_catalog.is_staff() AND (assigned_to = ( SELECT auth.uid() AS uid)))))
  WITH CHECK ((vantrelle_catalog.is_manager() OR (vantrelle_catalog.is_staff() AND (assigned_to = ( SELECT auth.uid() AS uid)))));

CREATE POLICY "manager insert" ON "vantrelle_catalog"."admin_tasks"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_manager());

CREATE POLICY "staff read" ON "vantrelle_catalog"."admin_tasks"
  FOR SELECT
  TO "authenticated"
  USING (vantrelle_catalog.is_staff());

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."admin_tasks" TO "authenticated";

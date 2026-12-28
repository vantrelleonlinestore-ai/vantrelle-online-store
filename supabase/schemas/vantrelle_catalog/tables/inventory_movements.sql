CREATE TABLE "vantrelle_catalog"."inventory_movements" (
  "id"              uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "variant_id"      uuid                     NOT NULL,
  "movement_type"   text                     NOT NULL,
  "quantity_change" integer                  NOT NULL,
  "note"            text,
  "reference_type"  text,
  "reference_id"    uuid,
  "created_at"      timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "inventory_movements_movement_type_check"
    CHECK ((movement_type = ANY (ARRAY['opening_stock'::text, 'restock'::text, 'sale'::text, 'return'::text, 'damage'::text, 'correction'::text]))),
  CONSTRAINT "inventory_movements_pkey" PRIMARY KEY (id),
  CONSTRAINT "inventory_movements_quantity_change_check" CHECK ((quantity_change <> 0)),
  CONSTRAINT "inventory_movements_variant_id_fkey" FOREIGN KEY (variant_id) REFERENCES vantrelle_catalog.product_variants(id) ON DELETE RESTRICT
);

ALTER TABLE "vantrelle_catalog"."inventory_movements"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."inventory_movements"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX inventory_movements_variant_created_idx ON vantrelle_catalog.inventory_movements USING btree (variant_id, created_at DESC);

CREATE POLICY "admin delete" ON "vantrelle_catalog"."inventory_movements"
  FOR DELETE
  TO "authenticated"
  USING (vantrelle_catalog.is_admin());

CREATE POLICY "staff insert" ON "vantrelle_catalog"."inventory_movements"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (vantrelle_catalog.is_staff());

CREATE POLICY "staff read" ON "vantrelle_catalog"."inventory_movements"
  FOR SELECT
  TO "authenticated"
  USING (vantrelle_catalog.is_staff());

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."inventory_movements" TO "authenticated";

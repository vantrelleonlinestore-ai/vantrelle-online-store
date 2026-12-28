CREATE TABLE "vantrelle_catalog"."cart_items" (
  "id"         uuid                     NOT NULL DEFAULT gen_random_uuid(),
  "cart_id"    uuid                     NOT NULL,
  "product_id" uuid                     NOT NULL,
  "variant_id" uuid                     NOT NULL,
  "quantity"   integer                  NOT NULL DEFAULT 1,
  "created_at" timestamp with time zone NOT NULL DEFAULT now(),
  "updated_at" timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT "cart_items_cart_id_product_id_variant_id_key" UNIQUE (cart_id, product_id, variant_id),
  CONSTRAINT "cart_items_pkey" PRIMARY KEY (id),
  CONSTRAINT "cart_items_quantity_check" CHECK (((quantity >= 1) AND (quantity <= 99))),
  CONSTRAINT "cart_items_cart_id_fkey" FOREIGN KEY (cart_id) REFERENCES vantrelle_catalog.carts(id) ON DELETE CASCADE,
  CONSTRAINT "cart_items_variant_id_fkey" FOREIGN KEY (variant_id) REFERENCES vantrelle_catalog.product_variants(id) ON DELETE SET NULL,
  CONSTRAINT "cart_items_product_id_fkey" FOREIGN KEY (product_id) REFERENCES vantrelle_catalog.products(id) ON DELETE RESTRICT
);

ALTER TABLE "vantrelle_catalog"."cart_items"
  ENABLE ROW LEVEL SECURITY;

ALTER TABLE "vantrelle_catalog"."cart_items"
  FORCE ROW LEVEL SECURITY;

CREATE INDEX cart_items_product_id_idx ON vantrelle_catalog.cart_items USING btree (product_id);

CREATE INDEX cart_items_variant_id_idx ON vantrelle_catalog.cart_items USING btree (variant_id);

CREATE POLICY "cart item owner delete" ON "vantrelle_catalog"."cart_items"
  FOR DELETE
  TO "authenticated"
  USING ((EXISTS ( SELECT 1
   FROM vantrelle_catalog.carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))));

CREATE POLICY "cart item owner insert" ON "vantrelle_catalog"."cart_items"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (((EXISTS ( SELECT 1
   FROM vantrelle_catalog.carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.user_id = ( SELECT auth.uid() AS uid)) AND (c.status = 'active'::text)))) AND (EXISTS ( SELECT 1
   FROM vantrelle_catalog.products p
  WHERE ((p.id = cart_items.product_id) AND (p.status = 'active'::text)))) AND (EXISTS ( SELECT 1
   FROM vantrelle_catalog.product_variants v
  WHERE ((v.id = cart_items.variant_id) AND (v.product_id = cart_items.product_id) AND (v.stock_quantity >= cart_items.quantity))))));

CREATE POLICY "cart item owner read" ON "vantrelle_catalog"."cart_items"
  FOR SELECT
  TO "authenticated"
  USING ((EXISTS ( SELECT 1
   FROM vantrelle_catalog.carts c
  WHERE ((c.id = cart_items.cart_id) AND ((c.user_id = ( SELECT auth.uid() AS uid)) OR vantrelle_catalog.is_staff())))));

CREATE POLICY "cart item owner update" ON "vantrelle_catalog"."cart_items"
  FOR UPDATE
  TO "authenticated"
  USING ((EXISTS ( SELECT 1
   FROM vantrelle_catalog.carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.user_id = ( SELECT auth.uid() AS uid)) AND (c.status = 'active'::text)))))
  WITH CHECK (((EXISTS ( SELECT 1
   FROM vantrelle_catalog.carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.user_id = ( SELECT auth.uid() AS uid)) AND (c.status = 'active'::text)))) AND (EXISTS ( SELECT 1
   FROM vantrelle_catalog.products p
  WHERE ((p.id = cart_items.product_id) AND (p.status = 'active'::text)))) AND (EXISTS ( SELECT 1
   FROM vantrelle_catalog.product_variants v
  WHERE ((v.id = cart_items.variant_id) AND (v.product_id = cart_items.product_id) AND (v.stock_quantity >= cart_items.quantity))))));

GRANT DELETE, INSERT, SELECT, UPDATE ON TABLE "vantrelle_catalog"."cart_items" TO "authenticated";

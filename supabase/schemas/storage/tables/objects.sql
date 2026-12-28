CREATE POLICY "VANTRELLE product image manager delete" ON "storage"."objects"
  FOR DELETE
  TO "authenticated"
  USING (((bucket_id = 'vantrelle-product-images'::text) AND vantrelle_catalog.is_manager()));

CREATE POLICY "VANTRELLE product image manager update" ON "storage"."objects"
  FOR UPDATE
  TO "authenticated"
  USING (((bucket_id = 'vantrelle-product-images'::text) AND vantrelle_catalog.is_manager()))
  WITH CHECK (((bucket_id = 'vantrelle-product-images'::text) AND vantrelle_catalog.is_manager()));

CREATE POLICY "VANTRELLE product image manager upload" ON "storage"."objects"
  FOR INSERT
  TO "authenticated"
  WITH CHECK (((bucket_id = 'vantrelle-product-images'::text) AND vantrelle_catalog.is_manager()));

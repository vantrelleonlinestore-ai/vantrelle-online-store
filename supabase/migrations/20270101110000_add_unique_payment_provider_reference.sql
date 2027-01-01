-- Prevent duplicate payment references for each provider.
CREATE UNIQUE INDEX IF NOT EXISTS payment_records_provider_reference_unique
ON vantrelle_catalog.payment_records (provider, provider_reference)
WHERE provider_reference IS NOT NULL
  AND provider_reference <> '';

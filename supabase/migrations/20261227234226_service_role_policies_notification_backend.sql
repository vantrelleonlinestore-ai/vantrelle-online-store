
drop policy if exists "service role manages notification delivery queue" on vantrelle_catalog.notification_delivery_queue;
create policy "service role manages notification delivery queue"
on vantrelle_catalog.notification_delivery_queue
for all to service_role using (true) with check (true);

drop policy if exists "service role manages notification admin settings" on vantrelle_catalog.notification_admin_settings;
create policy "service role manages notification admin settings"
on vantrelle_catalog.notification_admin_settings
for all to service_role using (true) with check (true);
;

# Expense Service Helm Chart

## Using an existing PostgreSQL Secret

To keep database credentials out of chart values and Git, create a Kubernetes
Secret before installing the chart. The Secret must be in the same namespace as
the release and contain these keys:

- `database-user`
- `database-password`
- `database-name`

For example, store those `key=value` entries in a local file outside the
repository, then create the Secret:

```sh
oc create secret generic expense-db \
  --from-env-file=/path/to/postgres-secret.env \
  --namespace your-namespace
```

Install or upgrade the chart with the Secret name:

```sh
helm upgrade --install expense-service ./apps/expense-service-chart \
  --set postgres.existingSecret=expense-db \
  --namespace your-namespace
```

The chart then references the existing Secret and does not render its own
PostgreSQL Secret. Do not commit the local credentials file or put credentials
in `values.yaml`. If `postgres.existingSecret` is unset, the chart renders its
own Secret instead.

### Helm 4 and OpenShift image triggers

OpenShift's image-trigger controller manages the PostgreSQL deployment's
container image. If Helm 4 reports a server-side apply conflict on that field,
rerun the upgrade with `--server-side=false` so Helm does not contend with the
controller's field ownership:

```sh
helm upgrade --install expense-service ./apps/expense-service-chart \
  --set postgres.existingSecret=expense-db \
  --namespace your-namespace \
  --server-side=false
```

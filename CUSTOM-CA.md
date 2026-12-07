# Using a custom CA bundle

Use this when a chart workload must connect to a TLS endpoint whose certificate
is signed by a private CA. The bundle should contain PEM-encoded CA certificates
only; do not put private keys in it.

## Create the Kubernetes Secret

Create the Secret in the namespace where the workload runs:

```shell
kubectl create secret generic custom-ca-bundle \
  --namespace <workload-namespace> \
  --from-file=ca.crt=./ca-bundle.crt
```

Replace the namespace with the chart's workload namespace (for example,
`namespace.name` where the chart has that setting).

## Mount the bundle

For Fulcio, CTLog, TSA, and Rekor, configure the extra volumes under `server`:

```yaml
server:
  extraVolumes:
    - name: custom-ca
      secret:
        secretName: custom-ca-bundle
        items:
          - key: ca.crt
            path: ca.crt
  extraVolumeMounts:
    - name: custom-ca
      mountPath: /etc/custom-ca
      readOnly: true
```

For CTLog Tiles and Rekor Tiles, configure `extraVolumes` and
`extraVolumeMounts` at the top level instead:

```yaml
extraVolumes:
  - name: custom-ca
    secret:
      secretName: custom-ca-bundle
      items:
        - key: ca.crt
          path: ca.crt
extraVolumeMounts:
  - name: custom-ca
    mountPath: /etc/custom-ca
    readOnly: true
```

The certificate will be available at `/etc/custom-ca/ca.crt`.

## Configure the application to trust the bundle

Mounting the file alone does not make an application trust it. Configure the
environment variable or setting supported by the image. For the charts with
`server.extraEnv` (Fulcio, CTLog, Rekor, CTLog Tiles, and Rekor Tiles), an
example for an image that honors `SSL_CERT_FILE` is:

```yaml
server:
  extraEnv:
    - name: SSL_CERT_FILE
      value: /etc/custom-ca/ca.crt
```

TSA uses the `server.env` map instead:

```yaml
server:
  env:
    SSL_CERT_FILE: /etc/custom-ca/ca.crt
```

Use the CA configuration supported by your image if it does not honor
`SSL_CERT_FILE`. Some applications treat this variable as a replacement for
the system trust bundle; include any public roots the workload also needs, or
use the application's supported append mechanism.

Other charts may provide dedicated CA settings. For example, Policy Controller
has `webhook.registryCaBundle`; prefer a chart-specific setting when one is
available.

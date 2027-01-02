# EX288 Practice Resources

Practice exercises and examples covering application deployment, container workflows, OpenShift CLI commands, and cloud-native development for the Red Hat Certified Specialist in OpenShift Application Development exam.

1. Create weather app using CLI

```bash
oc new-app quay.io/redhattraining/openshift-dev-deploy-cli-weather:1.0  \
-o yaml \
--name=weather > weather-app.yaml
```

2. Expose the service to create route

```bash
oc expose --name=weather service/weather
```

3. Create a docker registry secret

```bash
oc create secret docker-registry ghcr-secret --docker-server ghcr.io \
--docker-username $GHCR_USERNAME \
--docker-password $GHCR_PAT
```

4. Get the service account name used by build

```bash
oc get taskrun go-web-build-kcbbf-gz7t7 -n "$NS" \                                         
  -o jsonpath='{.spec.serviceAccountName}{"\n"}'
```

5. Link the registry secret as default for image pull by pods 

```bash
oc secrets link default ghcr-secret --for=pull  
```

6. Build the container iamge

```bash
podman build -f Containerfile -t ghcr.io/devakshaygupta/images-ubi-greetings:1.0.1
```

7. List images using crictl

```bash
crictl images
```

8. Remove image using crictl in nodes

```bash
crictl rmi bf7164778b6e
```

9. Delete all resources linked to label

```bash
oc delete all -l app=greetings
```

10. Create new application linked to Git Repository using specified Image as ImageStream

```bash
oc new-app --name builds-triggers \
--source-secret github-ssh \
--context-dir builds-triggers/versioned-hello/v1 $IMAGE~$GIT_REPO
```

11. Mount existing configmap as volume

```bash
oc set volumes deploy/mysql 
--add \
--type configmap \
--name initdb-volume \
--configmap-name initdb-cm \                      
--mount-path /tmp/init-d
```

12. Create a new persistent volume claim

```bash
oc set volumes deploy/mysql \                       
--add \
--name db-storage-v2 \
--type pvc \                                
--claim-mode rwo \
--claim-size 1Gi \
--claim-name db-storage-pvc \
--mount-path /var/lib/mysql
```

13. Set secrets as environemt variables

```bash
oc set env deploy/mysql \
--from=secret/mysql \
--prefix=MYSQL_
```

14. Add liveness probe

```bash
oc set probe deploy/expense-service \
--liveness \
--get-url=http://:8080/q/health/live \
--period-seconds=5 \
--timeout-seconds=1 \
--success-threshold=1 \
--failure-threshold=1 \
--initial-delay-seconds=5
```

15. To create fodler strcuture for helm chart

```bash
helm create my-helm-chart
```

16. To Validate template after modification

```bash
helm template -s templates/my-deployment.yaml .
```

17. To install a chart

```bash
helm install --wait my-helm-chart .
```

18. To package the chart

```bash
helm package .
```

19. To push the chart to repository

```bash
helm push my-chart.0.1.0.tgz oci://ghcr.io/devakshaygupta/charts
```

20. To login to a repository

```bash
helm repository login ghcr.io
```

21. To upgrade a chart to newer version 

```bash
helm upgrade --wait my-chart .
```

22. Start the pipeline run with custom gitconfig mount

```bash
tkn p start nodejs-build \                    
  -w name=shared,volumeClaimTemplateFile=volume-template.yaml \
  -w name=git-config,secret=git-clone-config
```

23. To view params or other details of task in given namesspace

```bash
tkn t describe skopeo-copy-internal  -o json \
| jq .spec.params
```

## Installing Shipwright Builds on OpenShift

Follow the [Shipwright direct installation instructions](https://shipwright.io/docs/getting-started/installation#installing-shipwright-builds-directly). Shipwright requires Tekton Pipelines; the controller will not start if the `taskruns.tekton.dev` CRD is missing or does not serve `tekton.dev/v1`.

On OpenShift, use the [OpenShift instructions in the Tekton installation guide](https://tekton.dev/docs/pipelines/install/). The commands below install Tekton directly (not through the Operator), so run them as a cluster administrator. They create the Tekton project, grant the Tekton service accounts the required SCC, and remove fixed UID/GID settings from the release before applying it. Install Mike Farah `yq` v4 first:

```bash
oc new-project tekton-pipelines
oc adm policy add-scc-to-user anyuid -z tekton-pipelines-controller -n tekton-pipelines
oc adm policy add-scc-to-user anyuid -z tekton-pipelines-webhook -n tekton-pipelines
curl --silent --location https://storage.googleapis.com/tekton-releases/pipeline/latest/release.notags.yaml \
  | yq 'del(.spec.template.spec.containers[].securityContext.runAsUser, .spec.template.spec.containers[].securityContext.runAsGroup)' \
  | oc apply -f -
```

Monitor the Tekton pods until they are running:

```bash
oc get pods -n tekton-pipelines --watch
```

For reproducible installations, replace `latest` with a specific Tekton release. Verify that Tekton serves the TaskRun API Shipwright needs:

```bash
oc get crd taskruns.tekton.dev
oc api-resources --api-group=tekton.dev
```

Install Shipwright Builds directly (requires cluster-admin permissions):

```bash
oc apply -f https://github.com/shipwright-io/build/releases/latest/download/release.yaml --server-side=true
curl --silent --location https://raw.githubusercontent.com/shipwright-io/build/main/hack/setup-webhook-cert.sh | bash
curl --silent --location https://raw.githubusercontent.com/shipwright-io/build/main/hack/storage-version-migration.sh | bash
```

For reproducible installations, replace `latest` and `main` in these URLs with the same Shipwright release tag. Install the sample strategies and confirm the strategy referenced by your `Build` exists:

```bash
oc apply -f https://github.com/shipwright-io/build/releases/latest/download/sample-strategies.yaml
oc get clusterbuildstrategies
```

### OpenShift UID and SCC configuration

The direct-install manifest may set `runAsUser: 1000` on the `shipwright-build-controller` and `shipwright-build-webhook` containers. OpenShift's restricted SCC rejects a fixed UID outside the namespace's allocated UID range. The preferred option is to remove that fixed UID and let OpenShift assign one; keep `seccompProfile: RuntimeDefault`:

```bash
oc patch deployment shipwright-build-controller -n shipwright-build --type=json \
  -p='[{"op":"remove","path":"/spec/template/spec/containers/0/securityContext/runAsUser"}]'
oc patch deployment shipwright-build-webhook -n shipwright-build --type=json \
  -p='[{"op":"remove","path":"/spec/template/spec/containers/0/securityContext/runAsUser"}]'
```

### Buildpacks access to the OpenShift internal registry

The image reference `image-registry.openshift-image-registry.svc:5000/builds-process/go-web` uses the internal OpenShift registry. The Buildpacks lifecycle `analyze` step must trust the registry certificate and have pull and push permissions. The steps below assume the registry certificate is signed by OpenShift's service CA and the image is in the `builds-process` project.

Create a configmap populated with the service CA bundle:

```bash
oc create configmap registry-ca -n builds-process
oc annotate configmap registry-ca \
  service.beta.openshift.io/inject-cabundle=true
oc get configmap registry-ca -n builds-process -o yaml
```

Wait for the configmap to contain `service-ca.crt`. If the registry uses a different CA, create the configmap from that CA's PEM file instead of running the service-CA commands above:

```bash
oc create configmap registry-ca -n builds-process \
  --from-file=service-ca.crt=/path/to/registry-ca.crt
```

Edit the `buildpacks` ClusterBuildStrategy (this changes the cluster-wide strategy, so it affects all builds that use it):

```bash
oc edit clusterbuildstrategy buildpacks
```

Add these volumes under `spec.volumes`, preserving the existing volumes:

```yaml
  - name: registry-ca
    configMap:
      name: registry-ca
  - name: merged-ca
    emptyDir: {}
```

In the `prepare` step, mount both volumes and append this command inside the existing shell script. It combines the UBI system CA bundle with the registry CA:

```yaml
      volumeMounts:
        - mountPath: /var/run/registry-ca
          name: registry-ca
          readOnly: true
        - mountPath: /merged-ca
          name: merged-ca
```

```bash
cat /etc/pki/tls/certs/ca-bundle.crt \
  /var/run/registry-ca/service-ca.crt \
  > /merged-ca/ca-bundle.crt
```

In both the `analyze` and `export` steps, preserve the existing environment variables and mounts, and add:

```yaml
      env:
        - name: SSL_CERT_FILE
          value: /merged-ca/ca-bundle.crt
      volumeMounts:
        - mountPath: /merged-ca
          name: merged-ca
          readOnly: true
```

Remove any `workspaces.cache.bound` shell check in `prepare`; Shipwright does not expand that Tekton workspace substitution. The existing permissions loop already handles `/cache`.

The analyzer also needs registry authorization. Grant pull and push roles to the service account used by the TaskRun. Set the TaskRun namespace and image namespace as appropriate; the image namespace below is `build-process`:

```bash
TASKRUN_NS=build-process
IMAGE_NS=build-process
TASKRUN='replace-with-taskrun-name'
SA=$(oc get taskrun "$TASKRUN" -n "$TASKRUN_NS" \
  -o jsonpath='{.spec.serviceAccountName}')
SA=${SA:-default}
SUBJECT="system:serviceaccount:${TASKRUN_NS}:${SA}"

oc policy add-role-to-user system:image-builder "$SUBJECT" -n "$IMAGE_NS"
oc policy add-role-to-user system:image-puller "$SUBJECT" -n "$IMAGE_NS"
```

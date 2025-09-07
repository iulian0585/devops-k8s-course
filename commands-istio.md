# Download Istio
curl -L https://istio.io/downloadIstio | sh -

# update k8s config
aws eks update-kubeconfig --name k8s --region eu-west-1

# Cli Install/Uninstall
istioctl install
istioctl uninstall --purge


# Egress gateway installation
istioctl install --set components.egressGateways[0].name=istio-egressgateway --set components.egressGateways[0].enabled=true

# Generate profiles:
istioctl manifest generate
istioctl manifest generate --set profile=demo
istioctl install -f ./tuned_deafault_settings.yaml

# Install istio
kubectl apply -f 1-istio-init.yaml
kubectl apply -f 2-istio-minikube.yaml
kubectl apply -f 3-kiali-secret.yaml

# Label namespace to enalbe sidecar on any pod
kubectl label namespace default istio-injection=enabled

# Install fleet-man app
kubectl apply -f 4-application-full-stack.yaml



# WebApp
kubectl port-forward svc/fleetman-webapp 8080:80
kubectl port-forward svc/fleetman-staff-service 8282
kubectl port-forward po/webapp-experimental-77df9758f-4dnx7 80

# Kiali-web
kubectl port-forward -n istio-system svc/kiali 8181:20001
# Kiali metrics
kubectl port-forward -n istio-system svc/kiali 8282:9090
# Jaeger-web
kubectl port-forward -n istio-system svc/tracing 8383:80
# Grafana-web
kubectl port-forward -n istio-system svc/grafana 8484:3000
# Prometheus-web
kubectl port-forward -n istio-system svc/prometheus 8585:3000
# Istio-ingress-gateway
kubectl port-forward -n istio-system svc/istio-ingressgateway 8686:80
while true; do curl http://localhost:8686/api/vehicles/driver/City%20Truck; echo; sleep 0.5; done
while true; do curl -s http://localhost:8686|grep title; echo; sleep 0.5; done

kubectl rollout restart deployment istiod -n istio-system

# Test DNS resolution from a pod
kubectl run tmp-shell --rm -i --tty --image nicolaka/netshoot -- /bin/bash
# Once inside the pod:
nslookup istiod.istio-system.svc.cluster.local

kubectl get pods -n kube-system -l k8s-app=kube-dns
kubectl logs -n kube-system -l k8s-app=kube-dns

kubectl get pods -n kube-system -l k8s-app=aws-node
kubectl logs -n kube-system -l k8s-app=aws-node


# Prometheus Operator Installation:
kubectl apply -f https://raw.githubusercontent.com/prometheus-operator/prometheus-operator/main/example/prometheus-operator-crd/monitoring.coreos.com_podmonitors.yaml
kubectl apply -f https://raw.githubusercontent.com/prometheus-operator/prometheus-operator/main/example/prometheus-operator-crd/monitoring.coreos.com_servicemonitors.yaml

# K8s metric server
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml


Why Istio:

1. Mutual TLS (PERMISSIVE/STRICT)
2. Circuit Breaking
3. Fault Injection
4. Dark Releases
5. Gateways
6. Load Balancing, stickiness
7. Traffic Management
8. Telemetry


eksctl create iamserviceaccount \
  --cluster=k8s \
  --namespace=kube-system \
  --name=aws-load-balancer-controller \
  --attach-policy-arn=arn:aws:iam::954976320138:policy/AWSLoadBalancerControllerIAMPolicy \
  --override-existing-serviceaccounts \
  --approve


# Add the EKS chart repo
helm repo add eks https://aws.github.io/eks-charts
helm repo update

# Install the controller
helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
  --namespace kube-system \
  --set clusterName=k8s \
  --set serviceAccount.create=false \
  --set serviceAccount.name=aws-load-balancer-controller


# For each public subnet
aws ec2 create-tags \
  --resources subnet-0cb5bf56f5ba572a2  subnet-0621f7b74a4cb61e7 \
  --tags Key=kubernetes.io/role/elb,Value=1 Key=kubernetes.io/cluster/k8s,Value=shared

kubectl get crds | grep istio | awk '{print $1}' | xargs -n1 kubectl delete crd
kubectl get po|awk '{print $1}'|xargs -n1 kubectl delete po

istioctl1.21.6 install --set revison=1-21-6
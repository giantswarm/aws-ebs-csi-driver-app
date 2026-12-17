{{/*
Ports of the HTTP(S) proxy set through upstream.proxy.http_proxy, as a YAML list.
*/}}
{{- define "aws-ebs-csi-driver.networkPolicy.proxyPorts" -}}
{{- $ports := list -}}
{{- with (.Values.upstream.proxy).http_proxy -}}
{{- $url := urlParse . -}}
{{- $ports = append $ports (regexFind "[0-9]+$" $url.host | default (ternary "443" "80" (eq $url.scheme "https"))) -}}
{{- end -}}
{{- toYaml $ports -}}
{{- end -}}

{{/*
Workloads outside kube-system and giantswarm are not covered by the platform allow-dns policy.
*/}}
{{- define "aws-ebs-csi-driver.networkPolicy.needsDNS" -}}
{{- if not (has .Release.Namespace (list "kube-system" "giantswarm")) -}}true{{- end -}}
{{- end -}}

{{/*
Whether the node plugin reads its instance metadata from IMDS. The default metadata sources include it.
*/}}
{{- define "aws-ebs-csi-driver.networkPolicy.nodeUsesIMDS" -}}
{{- $sources := .Values.upstream.node.metadataSources | default "" -}}
{{- if or (not $sources) (contains "imds" $sources) -}}true{{- end -}}
{{- end -}}

{{- define "aws-ebs-csi-driver.networkPolicy.cnpDNSEgress" -}}
- toEndpoints:
    - matchLabels:
        io.kubernetes.pod.namespace: kube-system
        k8s-app: coredns
    - matchLabels:
        io.kubernetes.pod.namespace: kube-system
        k8s-app: k8s-dns-node-cache
  toPorts:
    - ports:
        - port: "53"
          protocol: ANY
        - port: "1053"
          protocol: ANY
{{- end -}}

{{- define "aws-ebs-csi-driver.networkPolicy.npDNSEgress" -}}
- ports:
  - port: 53
    protocol: UDP
  - port: 53
    protocol: TCP
  - port: 1053
    protocol: UDP
  - port: 1053
    protocol: TCP
{{- end -}}

{{- define "aws-ebs-csi-driver.networkPolicy.cnpProxyEgress" -}}
{{- with (include "aws-ebs-csi-driver.networkPolicy.proxyPorts" . | fromYamlArray) }}
# HTTP(S) proxy.
- toEntities:
    - world
  toPorts:
    - ports:
      {{- range . }}
        - port: {{ . | quote }}
          protocol: TCP
      {{- end }}
{{- end }}
{{- end -}}

{{- define "aws-ebs-csi-driver.networkPolicy.cnpAlloyIngress" -}}
- fromEndpoints:
    - matchLabels:
        io.kubernetes.pod.namespace: kube-system
        app.kubernetes.io/name: alloy
        app.kubernetes.io/instance: alloy-metrics
  toPorts:
    - ports:
      {{- range .ports }}
        - port: {{ . | quote }}
          protocol: TCP
      {{- end }}
{{- end -}}

{{- define "aws-ebs-csi-driver.networkPolicy.npAlloyIngress" -}}
- from:
  - namespaceSelector:
      matchLabels:
        kubernetes.io/metadata.name: kube-system
    podSelector:
      matchLabels:
        app.kubernetes.io/name: alloy
        app.kubernetes.io/instance: alloy-metrics
  ports:
  {{- range .ports }}
  - port: {{ . }}
    protocol: TCP
  {{- end }}
{{- end -}}

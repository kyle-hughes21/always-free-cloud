# outputs.tf - K3s Workload Outputs

output "enabled" {
  description = "Whether k3s is enabled"
  value       = var.enabled
}

output "cluster_name" {
  description = "K3s cluster name"
  value       = var.cluster_name
}

output "kubeconfig_command" {
  description = "Command to get kubeconfig"
  value       = var.enabled ? "ssh ubuntu@${var.primary_instance_public_ip} 'sudo cat /etc/rancher/k3s/k3s.yaml'" : null
}

output "kubectl_access" {
  description = "How to access kubectl"
  value = var.enabled ? {
    ssh      = "ssh ubuntu@${var.primary_instance_public_ip}"
    get_kubeconfig = "scp ubuntu@${var.primary_instance_public_ip}:/etc/rancher/k3s/k3s.yaml ~/.kube/config"
    kubectl  = "kubectl --kubeconfig=~/.kube/config get nodes"
  } : null
}

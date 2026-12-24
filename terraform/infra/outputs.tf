output "vm_ips" {
  value = [for vm in yandex_compute_instance.vm : vm.network_interface[0].nat_ip_address]
}

output "vm_names" {
  value = [for vm in yandex_compute_instance.vm : vm.name]
}

output "control_ip" {
  value = yandex_compute_instance.control_vm.network_interface[0].nat_ip_address
}

output "control_name" {
  value = yandex_compute_instance.control_vm.name
}

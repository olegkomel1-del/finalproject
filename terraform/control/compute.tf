resource "yandex_compute_instance" "control_vm" {
  name        = "control-vm"
  hostname    = "control"
  platform_id = "standard-v2"
  zone        = "ru-central1-f"

  resources {
    cores  = 2
    memory = 4
  }

  boot_disk {
    initialize_params {
      image_id = var.vm_image_id
      size     = 10
      type     = "network-ssd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.control_subnet.id
    nat                = true
    security_group_ids = [yandex_vpc_security_group.control_sg.id]
  }

  metadata = {
    ssh-keys = "ubuntu:${var.ssh_public_key}"
  }

  scheduling_policy {
    preemptible = true
  }
}

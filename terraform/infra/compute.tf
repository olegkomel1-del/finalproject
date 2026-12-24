resource "yandex_compute_instance" "vm" {
  count = 3

  name        = "finalproject-vm-${count.index + 1}"
  hostname    = "node-${count.index + 1}"
  platform_id = "standard-v2"

  zone = element([
    "ru-central1-a",
    "ru-central1-d",
    "ru-central1-e",
  ], count.index)

  resources {
    cores  = 2
    memory = 4
  }

  boot_disk {
    initialize_params {
      image_id = var.vm_image_id
      size     = 20
      type     = "network-hdd"
    }
  }

  network_interface {
    subnet_id = element([
      yandex_vpc_subnet.subnet_a.id,
      yandex_vpc_subnet.subnet_d.id,
      yandex_vpc_subnet.subnet_e.id,
    ], count.index)
    nat                = true
    security_group_ids = [yandex_vpc_security_group.sg.id]
  }

  metadata = {
    ssh-keys = "ubuntu:${var.ssh_public_key}"
  }

  scheduling_policy {
    preemptible = true
  }
}

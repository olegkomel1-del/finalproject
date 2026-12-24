resource "yandex_vpc_network" "control_net" {
  name = "control-net"
}

resource "yandex_vpc_subnet" "control_subnet" {
  name           = "control-subnet"
  zone           = "ru-central1-f"
  network_id     = yandex_vpc_network.control_net.id
  v4_cidr_blocks = ["10.20.0.0/24"]
}

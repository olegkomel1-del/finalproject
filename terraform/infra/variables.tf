variable "folder_id" {
  description = "ID каталога Yandex Cloud"
  type        = string
}

variable "ssh_public_key" {
  description = "Публичный SSH-ключ для доступа к ВМ"
  type        = string
}

variable "vm_image_id" {
  description = "ID образа для ВМ"
  type        = string
  default     = "fd82uu29gi6lqjrrial8"
}

variable "vm_size" {
  description = "Тип ВМ"
  type        = string
  default     = "standard-v2"
}

variable "vm_cores" {
  description = "Количество vCPU"
  type        = number
  default     = 2
}

variable "vm_memory" {
  description = "Объём RAM в GB"
  type        = number
  default     = 4
}

variable "vm_disk_size" {
  description = "Размер диска в GB"
  type        = number
  default     = 20
}

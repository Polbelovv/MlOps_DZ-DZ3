# Файл: network.tf
# Network
resource "yandex_vpc_network" "network" {
  name = var.network
}

# NAT Gateway
resource "yandex_vpc_gateway" "nat_gateway" {
  name = "otus-nat-gateway"
  shared_egress_gateway {}
}

# Route Table с NAT
resource "yandex_vpc_route_table" "rt" {
  name       = "otus-route-table"
  network_id = yandex_vpc_network.network.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat_gateway.id
  }
}

# Security Group для доступа к кластеру
resource "yandex_vpc_security_group" "cluster_sg" {
  name        = "dataproc-ssh-access"
  description = "Security group for Dataproc cluster SSH access"
  network_id  = yandex_vpc_network.network.id

  ingress {
    description    = "SSH"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Jupyter Notebook"
    protocol       = "TCP"
    port           = 8888
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "YARN Web UI"
    protocol       = "TCP"
    port           = 8088
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "HDFS Web UI"
    protocol       = "TCP"
    port           = 9870
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Spark History Server"
    protocol       = "TCP"
    port           = 18080
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description    = "Outbound traffic"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

# Subnet
resource "yandex_vpc_subnet" "subnet" {
  zone           = var.zone
  name           = var.subnet_name
  network_id     = yandex_vpc_network.network.id
  v4_cidr_blocks = ["10.5.0.0/24"]
  route_table_id = yandex_vpc_route_table.rt.id
}

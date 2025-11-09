# Файл: dataproc.tf
# Spark Cluster Configuration

# Data source для чтения SSH ключа
data "local_file" "ssh_public_key" {
  filename = pathexpand(var.ssh_public_key_path)
}

# Spark Cluster
resource "yandex_dataproc_cluster" "spark_cluster" {
  name                = var.spark_cluster_name
  description         = "Spark cluster for OTUS homework"
  bucket              = yandex_storage_bucket.bucket.bucket
  zone_id             = var.zone
  ui_proxy            = true
  deletion_protection = false # Разрешает удаление через terraform destroy

  service_account_id = yandex_iam_service_account.sa.id

  cluster_config {
    version_id = var.dataproc_version

    # Мастер-подкластер
    subcluster_spec {
      name = "master-subcluster"
      role = "MASTERNODE"
      resources {
        resource_preset_id = var.master_preset
        disk_type_id       = "network-ssd"
        disk_size          = var.master_disk_size
      }
      subnet_id   = yandex_vpc_subnet.subnet.id
      hosts_count = 1
    }

    # Data-подкластер
    subcluster_spec {
      name = "data-subcluster"
      role = "DATANODE"
      resources {
        resource_preset_id = var.data_preset
        disk_type_id       = "network-ssd"
        disk_size          = var.data_disk_size
      }
      subnet_id   = yandex_vpc_subnet.subnet.id
      hosts_count = var.data_nodes_count
    }

    # Настройки Hadoop
    hadoop {
      services = ["HDFS", "YARN", "SPARK"]
      properties = {
        "yarn:yarn.resourcemanager.am.max-attempts" = "5"
      }
      ssh_public_keys = [data.local_file.ssh_public_key.content]
    }
  }

  depends_on = [
    yandex_storage_bucket.bucket,
    yandex_resourcemanager_folder_iam_binding.sa_editor,
    yandex_resourcemanager_folder_iam_binding.sa_storage_admin,
    yandex_resourcemanager_folder_iam_binding.sa_vpc_user,
    yandex_resourcemanager_folder_iam_binding.sa_compute_admin,
    yandex_resourcemanager_folder_iam_binding.dataproc_agent
  ]
}

# Bastion host for SSH access
resource "yandex_compute_instance" "bastion" {
  name        = "ssh-bastion-tf"
  platform_id = "standard-v2"
  zone        = var.zone

  resources {
    cores  = 2
    memory = 2
  }

  boot_disk {
    initialize_params {
      image_id = "fd86n9726b9nc43mr7ru" # Ubuntu 22.04
    }
  }

  network_interface {
    subnet_id = yandex_vpc_subnet.subnet.id
    nat       = true # Включаем внешний IP
  }

  metadata = {
    ssh-keys  = "ubuntu:${data.local_file.ssh_public_key.content}"
    user-data = <<-EOF
      #cloud-config
      packages:
        - python3-pip
        - python3-venv
        - s3cmd
      runcmd:
        - pip3 install jupyter pyspark findspark pandas
        - mkdir -p /home/ubuntu/notebooks
        - chown ubuntu:ubuntu /home/ubuntu/notebooks
        - sudo -u ubuntu nohup jupyter notebook --ip=0.0.0.0 --port=8888 --no-browser --allow-root --NotebookApp.token='' --NotebookApp.password='' --notebook-dir=/home/ubuntu/notebooks > /var/log/jupyter.log 2>&1 &
      EOF
  }

  scheduling_policy {
    preemptible = true # Для экономии средств
  }
}

# Файл: variables.tf

# Yandex Cloud authentication
variable "token" {
  description = "Yandex Cloud OAuth token"
  type        = string
  sensitive   = true
}

variable "cloud_id" {
  description = "Yandex Cloud ID"
  type        = string
}

variable "folder_id" {
  description = "Yandex Cloud folder ID"
  type        = string
}

variable "zone" {
  description = "The availability zone to use for resources"
  type        = string
}

# Network configuration
variable "network" {
  description = "The name of the VPC network"
  type        = string
}

variable "subnet_name" {
  description = "The name of the VPC subnet"
  type        = string
}

# SSH configuration
variable "ssh_public_key_path" {
  description = "The path to the SSH public key file"
  type        = string
}

# Storage configuration
variable "bucket_name" {
  description = "The name of the storage bucket to create"
  type        = string
}

variable "sa_name" {
  description = "The name of the service account to create"
  type        = string
}

# Spark Cluster configuration
variable "spark_cluster_name" {
  description = "Name of the Spark cluster"
  type        = string
}

variable "dataproc_version" {
  description = "Dataproc version"
  type        = string
}

variable "master_preset" {
  description = "Resource preset for master node"
  type        = string
}

variable "data_preset" {
  description = "Resource preset for data nodes"
  type        = string
}

variable "master_disk_size" {
  description = "Disk size for master node (GB)"
  type        = number
}

variable "data_disk_size" {
  description = "Disk size for data nodes (GB)"
  type        = number
}

variable "data_nodes_count" {
  description = "Number of data nodes"
  type        = number
}

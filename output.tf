# Файл: output.tf

# Storage bucket information
output "bucket_name" {
  description = "Name of the created storage bucket"
  value       = yandex_storage_bucket.bucket.bucket
}

output "bucket_url" {
  description = "Public URL of the storage bucket"
  value       = "https://${yandex_storage_bucket.bucket.bucket_domain_name}"
}

output "bucket_domain" {
  description = "Domain name of the storage bucket"
  value       = yandex_storage_bucket.bucket.bucket_domain_name
}

# Service account information
output "storage_service_account_id" {
  description = "ID of the service account for storage"
  value       = yandex_iam_service_account.sa.id
}

output "storage_service_account_name" {
  description = "Name of the service account"
  value       = yandex_iam_service_account.sa.name
}

# Static access keys (sensitive)
output "storage_access_key" {
  description = "Static access key for storage service account"
  value       = yandex_iam_service_account_static_access_key.sa-static-key.access_key
  sensitive   = true
}

# Spark Cluster information
output "spark_cluster_id" {
  description = "ID of the created Spark cluster"
  value       = yandex_dataproc_cluster.spark_cluster.id
}

output "spark_cluster_name" {
  description = "Name of the created Spark cluster"
  value       = yandex_dataproc_cluster.spark_cluster.name
}

output "spark_cluster_bucket" {
  description = "Bucket used by Spark cluster"
  value       = yandex_dataproc_cluster.spark_cluster.bucket
}

output "master_node_info" {
  description = "Master node information"
  value = {
    preset = var.master_preset
    disks  = "${var.master_disk_size}GB network-ssd"
  }
}

output "data_nodes_info" {
  description = "Data nodes information"
  value = {
    preset    = var.data_preset
    disks     = "${var.data_disk_size}GB network-ssd"
    count     = var.data_nodes_count
    total_cpu = var.data_nodes_count * 4
    total_ram = var.data_nodes_count * 16
  }
}

# Bastion host information
output "bastion_public_ip" {
  description = "Public IP address of the bastion host"
  value       = yandex_compute_instance.bastion.network_interface.0.nat_ip_address
}

output "jupyter_url" {
  description = "Jupyter Notebook access URL"
  value       = "http://${yandex_compute_instance.bastion.network_interface.0.nat_ip_address}:8888"
}

# Instructions for access and data copying
output "access_instructions" {
  description = "How to access the cluster and copy data"
  value       = <<EOT

  =============================================
  CLUSTER DEPLOYMENT COMPLETE!
  =============================================

  Access Information:

  1. Public Bucket URL: https://${yandex_storage_bucket.bucket.bucket_domain_name}

  2. Bastion Host (Jupyter & s3cmd):
     - SSH: ssh -i ~/.ssh/id_rsa ubuntu@${yandex_compute_instance.bastion.network_interface.0.nat_ip_address}
     - Jupyter: http://${yandex_compute_instance.bastion.network_interface.0.nat_ip_address}:8888

  3. Dataproc Cluster:
     - Check Yandex Cloud Console → Data Proc → ${var.spark_cluster_name} → Hosts tab for master node IP

  4. Web Interfaces (replace MASTER_IP with actual IP):
     - YARN: http://MASTER_IP:8088
     - HDFS: http://MASTER_IP:9870
     - Spark: http://MASTER_IP:18080

  5. Copy data from public S3 bucket to your bucket (run on bastion):
     s3cmd sync --acl-public --no-check-certificate s3://otus-mlops-source-data/ s3://${yandex_storage_bucket.bucket.bucket}/

  6. Copy data from your bucket to HDFS (run on master node):
     hadoop distcp \
       -D fs.s3a.aws.credentials.provider=org.apache.hadoop.fs.s3a.AnonymousAWSCredentialsProvider \
       -update \
       s3a://${yandex_storage_bucket.bucket.bucket}/ /user/ubuntu/source-data/

  7. Verify copied data:
     hdfs dfs -ls -R /user/ubuntu/source-data/
     hdfs dfs -du -h /user/ubuntu/source-data/

  =============================================
  EOT
}

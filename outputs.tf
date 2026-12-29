output "public_ip" {
  value = azurerm_public_ip.app.ip_address
}

output "public_fqdn" {
  value = azurerm_public_ip.app.fqdn
}

output "prestashop_url" {
  value = "http://${azurerm_public_ip.app.fqdn}/"
}

output "mysql_fqdn" {
  value = azurerm_mysql_flexible_server.main.fqdn
}

output "ansible_inventory_line" {
  value = "${azurerm_public_ip.app.fqdn} ansible_user=${var.admin_username} ansible_ssh_private_key_file=${replace(var.ssh_public_key_path, ".pub", "")}"
}
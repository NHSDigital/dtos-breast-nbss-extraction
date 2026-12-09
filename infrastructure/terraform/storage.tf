locals {
  # we dont want accounts to start with numbers
  base_storage_account_name = replace("sa${var.app_short_name}${var.environment}", "/[^0-9a-z]/", "")
  default_upload_group_name = "screening_${var.app_short_name}_${var.environment}_uploaders"

  upload_accounts_map = {
    for suffix, account in var.upload_accounts :
    "${local.base_storage_account_name}${suffix}" => {
      account_name        = "${local.base_storage_account_name}${suffix}"
      container_name      = account.container_name
      security_group_name = coalesce(account.security_group_name, local.default_upload_group_name)
      ip_addresses        = account.ip_addresses
    }
  }

  upload_containers = {
    for account_name, account in local.upload_accounts_map :
    "${account_name}-${account.container_name}" => account
  }
}

resource "azurerm_storage_account" "upload_accounts" {
  for_each                 = local.upload_accounts_map
  name                     = each.value.account_name
  resource_group_name      = azurerm_resource_group.deploy_resource_group.name
  location                 = azurerm_resource_group.deploy_resource_group.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  allow_nested_items_to_be_public   = false
  cross_tenant_replication_enabled  = false
  default_to_oauth_authentication   = true
  https_traffic_only_enabled        = true
  infrastructure_encryption_enabled = true
  min_tls_version                   = "TLS1_2"

  # Apply ip address filters if supplied
  dynamic "network_rules" {
    for_each = length(each.value.ip_addresses) > 0 ? [each.value.ip_addresses] : []

    content {
      default_action = "Deny"
      bypass         = ["AzureServices"]
      ip_rules       = network_rules.value
    }
  }

  # The endpoint is intentionally internet-routable; data access still requires authentication.
  # Please note, using public network access requires CCOE exemption setup at the subscription level
  # and approved by security team. Without this exemption in place, deployment of the storage
  # account will fail with a policy violation. For additional details, please see Risk ID 1386.
  public_network_access_enabled = true

  # The intention for the storage account is to provide Shared Key access and also Entra ID authentication.
  shared_access_key_enabled = true

  # We need to ensure that account names remain within the length limit
  # required by Azure. If the name exceeds, then we want to catch it early and provide a clear error message.
  lifecycle {
    precondition {
      condition     = can(regex("^[a-z0-9]{3,24}$", each.value.account_name))
      error_message = "Account name must be 3-24 characters long and contain only lowercase letters and numbers."
    }
  }
}

resource "azurerm_storage_container" "upload_containers" {
  for_each              = local.upload_containers
  name                  = each.value.container_name
  storage_account_id    = azurerm_storage_account.upload_accounts[each.value.account_name].id
  container_access_type = "private"
}

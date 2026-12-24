# An Automation account has a managed identity, as it does in this module by default. In an HCP Terraform or
# Terraform Enterprise policy set this checks every azurerm_automation_account in a plan, whichever module or
# resource block it comes from.
policy {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

resource_policy "azurerm_automation_account" "managed_identity_present" {
  enforcement_level = "advisory"

  enforce {
    condition     = core::length(attrs.identity) > 0
    error_message = "Add an identity block (or leave identity unset in the Libre DevOps module), so that runbooks can sign in to Azure without a password or certificate kept in the account. Ignore this if no runbook signs in to Azure, or if runbooks on a hybrid worker sign in as the worker's own machine, which stops working once the account has an identity."
  }
}

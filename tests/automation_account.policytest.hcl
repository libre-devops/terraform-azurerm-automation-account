policytest {
  targets = ["automation_account.policy.hcl"]
}

# What the module builds when only the required inputs are given.
resource "azurerm_automation_account" "module_defaults" {
  attrs = {
    identity = [{ type = "SystemAssigned" }]
  }
}

resource "azurerm_automation_account" "user_assigned_identity" {
  attrs = {
    identity = [{ type = "UserAssigned" }]
  }
}

# The module leaves the block out for identity = { type = "None" }.
resource "azurerm_automation_account" "no_identity" {
  expect_failure = true
  attrs = {
    identity = []
  }
}

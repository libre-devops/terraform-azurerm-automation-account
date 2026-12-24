<!--
  Keep the title and badges OUTSIDE the centered <div>: the Terraform Registry's markdown renderer
  does not parse markdown inside an HTML block, so a # heading or [![badge]] in the div renders as
  literal text on the registry. Only the logo (HTML) goes in the div.
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Terraform Azure Automation Account

One Azure Automation account with its runbooks, schedules, runtime environments, typed variables,
credentials and PowerShell module imports, each a map keyed by name.

[![CI](https://github.com/libre-devops/terraform-azurerm-automation-account/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-azurerm-automation-account/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-azurerm-automation-account?sort=semver&label=release)](https://github.com/libre-devops/terraform-azurerm-automation-account/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-azurerm-automation-account)](./LICENSE)

---

## Overview

```hcl
module "automation_account" {
  source  = "libre-devops/automation-account/azurerm"
  version = "~> 5.0"

  resource_group_id = module.rg.ids["rg-ldo-uks-dev-001"]
  location          = "uksouth"
  tags              = module.tags.tags

  name = "aa-ldo-uks-dev-001"
}
```

That call creates a Basic account with a system-assigned identity. Every other setting has a
default that a variable overrides.

- **One account, children as maps.** The account is top-level; runbooks, schedules, runtime
  environments, variables, credentials and modules are each a map keyed by name, and a
  `job_schedule` names the runbook and schedule it binds.
- **Runbooks.** Give the body inline with `content` or from a URI with `publish_content_link`, and
  attach a `runtime_environment` (the PowerShell or Python language and version) instead of global
  modules; a validation checks that every runbook has a body.
- **Typed variables, one map.** `variables` is a single map where each entry's `type` (string,
  int, bool, datetime, or object) routes it to the right typed resource; set `encrypted = true`
  for secrets.
- **Identity and security settings.** A system-assigned identity unless `identity` is set
  (`identity = { type = "None" }` for none, or user-assigned identities with `identity_ids`),
  customer-managed key `encryption`, `public_network_access_enabled` and
  `local_authentication_enabled`. The `identity_principal_ids` output gives the system-assigned
  principal id.

Scope: the account and the child resources above. DSC, hybrid workers, watchers, source control and
software update configurations are not included; compose them alongside.

## Upgrading from 5.0.x to 5.1.0

`identity` now takes the shape every Libre DevOps module uses. An account without `identity` still
gets a system-assigned identity, so its plan does not change. What changes:

- `identity = { type = "None" }` leaves the account with no identity. `identity = null` used to do
  that and now means SystemAssigned, so an account that passed `identity = null` gains a
  system-assigned identity in place on the next apply; nothing is replaced. To keep it without one:

  ```hcl
  identity = { type = "None" }
  ```

- `identity.type` is required. `identity = {}`, which gave a system-assigned identity before,
  fails the plan: remove the line (unset means SystemAssigned) or write
  `identity = { type = "SystemAssigned" }`.
- The plan checks what the provider or Azure refused at apply: `identity.type` must be `None`,
  `SystemAssigned`, `UserAssigned` or `"SystemAssigned, UserAssigned"`; `identity_ids` is required
  for a `UserAssigned` type and not allowed for the others; and `encryption` needs an identity.

## Examples

- [`examples/minimal`](./examples/minimal) - a Basic account, applied and destroyed in CI.
- [`examples/complete`](./examples/complete) - a runtime environment, an inline and a URI runbook,
  a schedule, a job schedule linking them, typed variables, and a gallery module.

## Terraform policy

[`policies`](./policies) holds [Terraform policies](https://developer.hashicorp.com/terraform/policy) for
the resources this module manages. In an HCP Terraform or Terraform Enterprise policy set they check
every plan, whichever module or resource block a resource comes from.

| Policy | Resource | What it asks for |
|--------|----------|------------------|
| `managed_identity_present` | `azurerm_automation_account` | Add an identity block (or leave identity unset in the Libre DevOps module), so that runbooks can sign in to Azure without a password or certificate kept in the account. Ignore this if no runbook signs in to Azure, or if runbooks on a hybrid worker sign in as the worker's own machine, which stops working once the account has an identity. |

They warn and never stop a run, and the module works the same without them. To use them, copy the
folder at a release tag into the repository behind your policy set, and raise `enforcement_level` on
the ones that should stop a run. They need Terraform 1.17 or later. `just policy` checks them with
[`tfpolicy`](https://developer.hashicorp.com/terraform/policy/install), and the
[Terraform policy standards](https://libredevops.org/docs/documents/terraform-policy-standards) say how
they are written.

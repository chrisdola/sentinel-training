# Publishing Policy Sets

## Overview

Policies are consumed in TFE/TFC by publishing a Policy Set which is essentially just a collection of policies/modules. 

There are many great resources already available discussing policy sets and how they can be used, so this document will just cover the basics. 

- [Policy Set Tutorial](https://developer.hashicorp.com/terraform/tutorials/policy/sentinel-cloud-integration)
- [Policy Set Publishing Workflows](https://developer.hashicorp.com/terraform/cloud-docs/workspaces/policy-enforcement/manage-policy-sets#policy-publishing-workflows)

> [!WARNING]
> It is _highly_ discouraged to manage policies directly in the TFC/TFE UI. Instead, all policies should be managed in a VCS and published with either the VCS connection or via the API/TFE Provider.  

## What is in a policy set?

A policy set consists of a `sentinel.hcl` file which dictates which modules & policies are included in the policy set. Any custom modules that are not included in the [standard imports](https://developer.hashicorp.com/sentinel/docs/imports) available in Sentinel must be defined explicitly. 

**Example:** 

```js
import "module" "report" {
    source = "./modules/report/report.sentinel"
}

policy "rds-encryption-at-rest-enabled" {
    source = "./policies/rds/rds-encryption-at-rest-enabled.sentinel"
    enforcement_level = "advisory"
}

policy "rds-minor-version-upgrade-enabled" {
    source = "./policies/rds/rds-minor-version-upgrade-enabled.sentinel"
    enforcement_level = "advisory"
}
```

## Using external sources

Policy Sets can reference external policies and modules from other repos. 

Refer to [this](./tips_and_tricks.md#using-external-sources) section in the Tips and Tricks doc. 
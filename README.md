# HashiCorp Sentinel Policy Development

## Overview

This repository provides training, guidance, and tips for developing HashiCorp Sentinel policies. While there are a significant amount of resources already available for policy development, the goal of the tutorials in this repo is to provide insight into the _thought process_ while writing Sentinel policies.  

## Repository Structure

```
├── README.md                              
├── cheatsheet.md                          # Quick reference for Sentinel operations
├── helpful-resources.md                   # Links to tools, policy libraries, and plugin development
├── tips_and_tricks.md                     # Useful tips for policy development
├── images/                                # Shared images
├── 1_generating_and_using_mock_data/      # Lesson: Understanding and obtaining Sentinel mock data
│   ├── README.md
│   └── images/
├── 2_sentinel_tests/                      # Lesson: Writing and running Sentinel tests
│   └── README.md
├── 3_writing_your_first_policy/           # Lesson: EC2 root block device encryption policy
│   ├── README.md
│   ├── code/
│   └── images/
├── 4_handling_resource_references/        # Lesson: S3 bucket encryption with linked resources
│   ├── README.md
│   ├── code/
│   └── images/
├── 5_using_sentinel_modules/              # Lesson: Writing and consuming reusable modules
│   ├── README.md
│   └── code/
└── 6_publishing_policy_sets/              # Lesson: Publishing policies to TFE/TFC
    └── README.md
```

## Contents

### Tutorials

Each tutorial builds on the knowledge shared in the previous tutorials. Beginners should start from #1 and work through each in order to avoid missing concepts. 

| Lesson | Description |
|--------|-------------|
| [1. Generating and Using Mock Data](1_generating_and_using_mock_data/README.md) | Learn what Sentinel mock files are, how to download them from TFE/TFC, and how to use them in your policies |
| [2. Sentinel Tests](2_sentinel_tests/README.md) | Learn how to write and run Sentinel tests to validate policies during development and in CI pipelines |
| [3. Writing Your First Policy](2_writing_your_first_policy/README.md) | Step-by-step guide to create a policy ensuring all EC2 instances have root block device encryption enabled |
| [4. Handling Resource References](3_handling_resource_references/README.md) | Learn to write a policy requiring S3 bucket encryption, including handling linked resources across multiple Terraform resources |
| [5. Using Sentinel Modules](4_using_sentinel_modules/README.md) | Learn to write, test, and consume reusable Sentinel modules to reduce code duplication across policies |
| [6. Publishing Policy Sets](5_publishing_policy_sets/README.md) | Learn how to publish and manage policy sets in TFE/TFC using VCS or API workflows |

### Tutorial Format

All the tutorials that involve writing policies will include a `code` directory with the sentinel policies and any sentinel modules used.

Additionally, the terraform code required to generate the mock data for a `PASS` of the policy is included in the `terraform` directory. 

``` js
chris.lamendola@chris 3_handling_resource_references % tree code
code
├── modules
│   └── report
│       └── report.sentinel
├── policies
│   ├── require_s3_bucket_encryption.sentinel
│   └── test
│       └── require_s3_bucket_encryption
│           ├── encryption_disabled.hcl
│           ├── encryption_enabled.hcl
│           └── mocks
│               ├── encryption_disabled_tfconfig.sentinel
│               └── encryption_enabled_tfconfig.sentinel
└── terraform
    ├── main.tf
    └── test-module
        └── main.tf
```



### Reference Materials

- [Cheatsheet](cheatsheet.md) - Common Sentinel operations with practical examples including `filter`, `collection.reject`, `collection.filter`, and more
- [Tips and Tricks](tips_and_tricks.md) - Useful tips including policy descriptions in output, UI overrides, and using external sources
- [Helpful Resources](helpful-resources.md) - Curated links to:
  - Development tools (Sentinel Playground)
  - Pre-built policy sets (CIS, FSBP)
  - Plugin development documentation

## Getting Started

1. Review the [cheatsheet](cheatsheet.md) to familiarize yourself with Sentinel syntax and operations
2. Work through the lessons in order, starting with [Generating and Using Mock Data](1_generating_and_using_mock_data/README.md)


## Additional Resources

- [Helpful Links](helpful-resources.md)

# HashiCorp Sentinel Policy Development

## Overview

This repository provides training, guidance, and tips for developing HashiCorp Sentinel policies. It includes hands-on tutorials, a cheatsheet for common operations, and helpful resources for policy development.

## Repository Structure

```
├── README.md                              # This file
├── cheatsheet.md                          # Quick reference for Sentinel operations
├── helpful-resources.md                   # Links to tools, policy libraries, and plugin development
├── 1__require_ec2_block_device_encryption # Tutorial: EC2 root block device encryption policy
│   ├── README.md
│   ├── code/
│   └── images/
└── 2__require_s3_bucket_encryption        # Tutorial: S3 bucket encryption policy
    ├── README.md
    ├── code/
    └── images/
```

## Contents

### Tutorials

| Tutorial | Description |
|----------|-------------|
| [1. Require EC2 Block Device Encryption](1__require_ec2_block_device_encryption/README.md) | Step-by-step guide to create a policy ensuring all EC2 instances have root block device encryption enabled |
| [2. Require S3 Bucket Encryption](2__require_s3_bucket_encryption/README.md) | Learn to write a policy requiring server-side encryption for S3 buckets, including handling linked resources |

### Reference Materials

- [Cheatsheet](cheatsheet.md) - Common Sentinel operations with practical examples including `filter`, `collection.reject`, `collection.filter`, and more
- [Helpful Resources](helpful-resources.md) - Curated links to:
  - Development tools (Sentinel Playground)
  - Pre-built policy sets (CIS, FSBP)
  - Plugin development documentation

## Getting Started

1. Review the [cheatsheet](cheatsheet.md) to familiarize yourself with Sentinel syntax and operations
2. Work through the tutorials in order, starting with [EC2 Block Device Encryption](1__require_ec2_block_device_encryption/README.md)
3. Use the [Sentinel Playground](https://play.sentinelproject.io/) to test and iterate on your policies

## Additional Resources

- [Helpful Links](helpful-resources.md)

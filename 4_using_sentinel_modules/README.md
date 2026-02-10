# 4. Using Sentinel Modules

## Overview
This tutorial will focus on writing, testing, and consuming sentinel modules. 


## What are Sentinel modules?

Sentinel modules are reusable sets of code that can be imported into policies for reuse. This helps reduce the amount of code that is reused across a large set of policies. 

Modules are just normal Sentinel code with any number of functions that a user can call. 

In fact, we've been using a custom module in all the Sentinel policies we've written so far: `report`. This module is responsible for taking the list of violations and displaying them to the user in a way that is consistently formatted. 

> [!INFO]
> Realistically, all policies should have at least a shared reporting module that standardizes the violation reporting across all policies.. 

## Using a module

Using a module requires two pieces:

1) The module needs to be imported to the policy set in the sentinel.hcl file or to each test HCL file via a `import "module"` block. 

    The source field must be the relative path to the module. 

    ``` js
    import "module" "report" {
        source = "./modules/report/report.sentinel"
    }
    ```



2) The module must be imported into the policy

    ``` js
    import "report" as report
    ``` 

## Writing a module

If you've been paying attention to the policies we have written so far, you'd notice that a couple 
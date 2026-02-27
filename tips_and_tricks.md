# Tips and Tricks

## Policy Descriptions in Output

The default policy description seen in the output is pulled from the first comment directly above the `main` rule in the policy. 


**Policy code:**
```js
// Main rule - Block s3 buckets without encryption enabled
main = rule {
	violations is empty
}
```

**Output:**
```js

      require_s3_bucket_encryption.sentinel:87:1 - Rule "main"
        Description:
          Main rule - Block s3 buckets without encryption enabled

        Value:
          false
```


## Policy Description in TFC/TFE UI

The Description in the UI can be overriden by including comments at the top of the policy. 

**Policy code:**
```js
# This is a test rule
# Control ID: 12345

# This rule defaults to true
main = rule { true } 
```

**UI Description**

![](images/ui_override_description.png)


## Policy Sets using external sources for policies

A Policy Set can point to policies in a separate repo using the `source` field of each policy. 

[Docs Reference](https://developer.hashicorp.com/sentinel/docs/configuration/remote-sources#git-git)

```js
policy "sentinel-policy-gh-test" {
  source = "git::git@github.com/chrisdola/sentinel-policy-gh-test.git"
  enforcement_level = "soft-mandatory"
}
```

> [!NOTE]
> This can also be used in combination with SSH keys installed on a custom TFC/TFE agent to access non-public repos as well. 

# Sentinel Do's and Don'ts 


## DO

- Base policies off of clearly written, tightly scoped controls
- Limit policies to a _single_ control.
- Include standard information in every policy that are set as constants (name, description, remediation_steps, etc)
- Create a standardized, shared reporting module that handles formatting all violations. 
- Create shared modules for retrieving resources from tfstate/v2, tfconfig/v2, and tfplan/v2 data.
- Limit print statements. They can cause excessive, unnecessary logging. 
- Clearly define the process for releasing policies (include timeframes for communications and how long each policy will be advisory before being set to hard-mandatory)


## Don't

- Group multiple controls into a single policy
- Use excessive looping to iterate through collections of resources
- Leave policies as soft-mandatory. This will create excessive overhead for the team responsible for approving the exceptions. 
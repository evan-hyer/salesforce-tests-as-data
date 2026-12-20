---
name: salesforce-tests-as-data
description: Build data-driven Apex tests from static resources. Use when adding or reviewing executable business examples, acceptance tables, or regression coverage for an Apex service or a Lightning component's controller.
---

# Turn a business decision into executable examples

Inspect the target repository's instructions, sfdx-project.json, package directories, existing Apex tests and metadata API versions. Reuse its conventions. Pick one observable decision and identify the public entry point. Keep unrelated application behavior unchanged.

## Establish the contract

- Derive expected outcomes from the supplied policy, ticket or approved examples. Flag ambiguous outcomes for review. Never regenerate expected values from current application responses.
- Give each case a stable name. Include a normal case, neighboring values around a threshold, an exclusion that overrides eligibility, and invalid input where relevant. Specify units and rounding. Check reasons or side effects when equal amounts can mask different decisions.
- For example, a store offering free shipping from $50 could use these rows. Replace the schema and values with the target domain.

```csv
case,subtotalCents,localPickup,shippingCents,reason
just-below,4999,false,599,standard
at-threshold,5000,false,0,free
pickup-wins,5000,true,0,pickup
```

## Implement a small runner

Store synthetic examples in a uniquely named StaticResource with matching .resource-meta.xml. Use the project's API version and a text content type. In an @IsTest method query StaticResource.Body once by name, decode it and handle LF and CRLF. Avoid SeeAllData. Keep setup records in test factories where needed.

Call the same public Apex method used by the application. Catch only the expected exception type around that call and fail if an invalid row succeeds. Include the case name in every assertion. For DML, check the saved state or emitted records. Plan for governor limits across rows and use a bulk method when available. Keep Lightning rendering and access checks separate.

Run a validation-only deployment against an authorized development org, adapting the directory and test name.

    sf project deploy start --dry-run --source-dir force-app --target-org DEV_ALIAS --test-level RunSpecifiedTests --tests ShippingExamplesTest --wait 10

Check deployment status, test count and failures. For a pending job retrieve the final report with sf project deploy report. Avoid deploying changes to a live org as part of a test.

Reject empty tables, invalid headers, duplicate case names, bad field counts and malformed values. Simple comma splitting works only for unquoted fields without embedded separators or newlines. Use a CSV library or JSON when the domain needs richer values.

## Verify sensitivity

Run the baseline. In an isolated copy, change an inclusive threshold to an exclusive one or alter a single expected value. Confirm the named case fails, discard only that temporary edit and rerun the clean suite. Report what ran, which cases detected the defect, and any missing prerequisites. Document how to add a row. During refactors keep reviewed examples stable and call out changes to the runner or contract separately.

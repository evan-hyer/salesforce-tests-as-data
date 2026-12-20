---
name: salesforce-tests-as-data
description: Build data-driven Apex tests from static resources. Use when adding or reviewing executable business examples, acceptance tables, or regression coverage for an Apex service or a Lightning component's controller.
---

# Turn a business decision into executable examples

Inspect the target repository's instructions, sfdx-project.json, package directories, existing Apex tests and metadata API versions. Reuse its conventions. Pick one observable decision and identify the public entry point. Keep unrelated application behavior unchanged.

## Establish the contract

- Derive expected outcomes from the supplied policy, ticket or approved examples. Flag ambiguous outcomes for review. Never regenerate expected values from current application responses.
- Give each case a stable name. Include an eligible record, an exclusion, a retry and an ownership conflict where relevant. For record changes, compare persisted owners, child counts and deadlines.
- For example, a Service Cloud team routing Cases could use these rows. Replace the schema and values with the target domain.

```csv
scenario,owner,priority,clicks,finalOwner,callbacks
urgent,agent,High,1,tier2,1
retry,agent,High,2,tier2,1
already-routed,tier2,High,1,tier2,0
```

## Implement a small runner

Store synthetic examples in a uniquely named StaticResource with matching .resource-meta.xml. Use the project's API version and a text content type. In an @IsTest method query StaticResource.Body once by name, decode it and handle LF and CRLF. Avoid SeeAllData. Keep setup records in test factories where needed.

Call the same public Apex method used by the application. Catch only the expected exception type around that call and fail if an invalid row succeeds. Include the case name in every assertion. For DML, check the saved state or emitted records. Plan for governor limits across rows and use a bulk method when available. Keep Lightning rendering and access checks separate.

Parse the table into named, typed scenario fields. Reject invalid tokens and conflicting expectations for identical inputs. For DML workflows use one named no-argument @IsTest method per example, delegating to a common helper. Check that the expected row names match the table so additions cannot silently disappear. Keep a single loop for pure calculations when independent reruns are unnecessary.

## Exercise Salesforce boundaries

- Build isolated fixtures with a test factory. Put shared setup objects in @TestSetup, separate setup and non-setup DML, and look up queues by developer name. Use synthetic data. Requery persisted records and related children by ID after Test.stopTest().
- Exercise an allowed and a restricted actor with System.runAs. Verify the permission preconditions. Inspect sharing, user-mode SOQL and DML, CRUD and field access separately. A different owner alone does not test denied access. Direct Apex invocation does not verify the Lightning class-access gate.
- For bulk entry points, submit a representative mixed batch in one call. Check result keys, duplicate children and exact record relationships. Test the documented upper boundary and an oversized request. Measure Limits deltas inside Test.startTest() around the action, excluding setup. Document any assumptions about flows or triggers. Avoid imposing a bulk interface on unrelated single-record UI work.
- Test invalid IDs, unavailable records and partial-write risks where applicable. Force a realistic second-write failure, catch only the intended exception, verify its message and query for orphaned records before the test ends. In an isolated copy confirm that removing rollback causes a failure.
- Test Lightning separately with the project's Jest tooling. Verify pending clicks, error recovery, stale responses after navigation and refresh failures after a successful save. Mocked Apex responses prove UI behavior only.

## Validate the suite

Run a validation-only deployment against an authorized development org, adapting the directory and repeating --tests for every relevant class.

    sf project deploy start --dry-run --source-dir force-app --target-org DEV_ALIAS --test-level RunSpecifiedTests --tests CaseHandoffTest --tests CaseHandoffAccessTest --tests CaseHandoffBulkTest --tests CaseHandoffFailureTest --wait 10

Check deployment status, test count and failures. For a pending job retrieve the final report with sf project deploy report. Avoid deploying changes to a live org as part of a test.

Reject empty tables, invalid headers, duplicate case names, bad field counts and malformed values. Simple comma splitting works only for unquoted fields without embedded separators or newlines. Use a CSV library or JSON when the domain needs richer values.

## Verify sensitivity

Run the baseline. In an isolated copy, move a callback due date by one day or change an expected owner. Confirm the named case fails, discard only that temporary edit and rerun the clean suite. Report what ran, which cases detected the defect, and any missing prerequisites. Document how to add a row. During refactors keep reviewed examples stable and call out changes to the runner or contract separately.

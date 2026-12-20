# Service Cloud | Who calls the customer back?

A support agent sends a high-priority Case to Tier 2. The queue owns the investigation. The agent still owes the customer an update today. This Lightning record page action saves both commitments in one Salesforce transaction.

[Read the walkthrough](ARTICLE.md) · [Review eight examples](force-app/main/default/staticresources/CaseHandoffExamples.resource) · [Reuse the agent skill](.agents/skills/salesforce-tests-as-data/SKILL.md)

| Starting point | Case owner after handoff | Callback Tasks created |
| --- | --- | --- |
| Open, High, owned by agent | Support Tier 2 | One for the agent, due today |
| Same handoff clicked twice | Support Tier 2 | One total |
| Already in Tier 2 | Support Tier 2 | None |
| Closed, lower priority or owned by another team | Unchanged | None |

## Validate without changing an org

Use Salesforce CLI and a development org supporting API 67.0. Substitute your alias for dev-org. The sample assumes standard Case statuses New and Closed, Phone origin, High/Medium/Low priorities and Not Started Tasks. Local automation may affect results.

The access tests use the standard Salesforce profiles `Standard User` and `Minimum Access - Salesforce`. Use an isolated development org with those profiles. Adapt the factory if your org uses different permissions or profile names.

    sf project deploy start --dry-run --source-dir force-app --target-org dev-org --test-level RunSpecifiedTests --tests CaseHandoffTest --tests CaseHandoffAccessTest --tests CaseHandoffBulkTest --tests CaseHandoffFailureTest --wait 10

Expect **17 independently reported Apex methods**. The tests use native Apex assertions, a [test data factory](force-app/main/default/classes/CaseHandoffFactory.cls) and isolated records. No test library or existing customer records are required.

| Suite | Methods | What it checks |
| --- | ---: | --- |
| [Business examples](force-app/main/default/classes/CaseHandoffTest.cls) | 8 | One named method per CSV row, including a repeat request |
| [Access](force-app/main/default/classes/CaseHandoffAccessTest.cls) | 2 | A standard agent transfers an owned Case. A minimum-access user cannot read Cases. |
| [Bulk](force-app/main/default/classes/CaseHandoffBulkTest.cls) | 2 | A mixed 200-Case request and rejection of 201 IDs before querying |
| [Failures](force-app/main/default/classes/CaseHandoffFailureTest.cls) | 5 | Missing ID, wrong object, empty batch, deleted Case and failed transfer rollback |

Run **nine Lightning tests** with Node.js 24 and npm. GitHub Actions runs these on pushes and pull requests. Apex validation requires the separate authenticated CLI command above.

    npm ci
    npm test

## Add a scenario

1. Add a unique row to the [CSV](force-app/main/default/staticresources/CaseHandoffExamples.resource). Keep fields unquoted and free of commas. Use symbolic owners `agent`, `tier2` or `other`. A callback deadline can be `today` or `tomorrow`. Use `none` for both callback fields when the count is zero.
2. Register the name in the expected set in `readScenario`. Add a corresponding method such as `@IsTest static void newPolicy() { check('new-policy'); }`. Use distinct inputs and review policy changes before editing expectations.
3. Run the validation above. For an already deployed test class, rerun one scenario with `sf apex run test --tests CaseHandoffTest.repeatClick --target-org dev-org --result-format human --wait 10`.

## Bulk API and transaction boundaries

Apex callers can pass 1–200 distinct IDs to `CaseHandoff.escalateMany(Set<Id>)`. Results are keyed by Case ID. Closed, lower-priority and non-owned Cases get individual outcomes. An unavailable ID rejects the request before writes. A failed save rolls back all callback and ownership changes in that call.

The mixed-batch test allows two SOQL queries and three DML statements including the savepoint. These are project budgets in a clean org. Inspect additional flows and triggers before using them elsewhere.

## Try it in Service Cloud

1. In a disposable development org, run the command above without `--dry-run`. Assign access with `sf org assign permset --name CaseHandoffAgent --target-org dev-org`.
2. In Setup → Queues, add Tier 2 staff to **Support Tier 2**. It ships without members. The permission set grants Apex class access only. Check that the agent can transfer Cases and create Tasks. Review Case visibility after transfer.
3. In Lightning App Builder, add **Tier 2 Case Handoff** to a Case record page. Save and activate it for the test app.
4. On a new High priority Case you own, click **Send to Tier 2**. Check the Case owner and your Tasks list. Refresh the activity timeline if needed. Repeat while Tier 2 owns it and check that no duplicate appears.

This manual handoff does not dispatch through Omni-Channel or track entitlement milestones. A new handoff after reassignment to an agent can create a fresh callback.

## Reuse the skill

Copy the [salesforce-tests-as-data folder](.agents/skills/salesforce-tests-as-data/) into your project's `.agents/skills/` directory. Start a new Codex session there and try this prompt.

> Use $salesforce-tests-as-data to test our Case reopening flow. Cover an eligible reopen, a duplicate request and an unauthorized agent. Verify saved ownership, status and follow-up Tasks. Flag missing policy decisions.

For a different test boundary, see the [.NET HTTP example](https://github.com/evan-hyer/dotnet-tests-as-data).

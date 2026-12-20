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

    sf project deploy start --dry-run --source-dir force-app --target-org dev-org --test-level RunSpecifiedTests --tests CaseHandoffTest --wait 10

Expect two Apex test methods. One runs eight scenarios, the other rejects a missing Case ID. Run seven Lightning tests with Node.js 24 and npm.

    npm ci
    npm test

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

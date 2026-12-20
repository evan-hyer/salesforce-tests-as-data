# The Case moved to Tier 2. Who calls the customer?

At 4:45 p.m. a support agent promises an update before the end of the day. She transfers the Case and it disappears from **My Cases**. Where will she see her promise?

In this example the answer is **My Tasks**. The investigation belongs to the queue. The callback belongs to the agent. Checking only the Case owner would miss half the workflow.

## Review the handoff with a support lead

[Matteo Vaccari’s Tests as data](https://martinfowler.com/articles/tests-as-data.html) describes keeping customer expectations readable and independent of implementation details. Here the agreement lives in a [CSV static resource](force-app/main/default/staticresources/CaseHandoffExamples.resource). Compare three rows.

| Starting owner | Clicks | Last response | Final owner | New callbacks |
| --- | --- | --- | --- | --- |
| Agent | 1 | routed | Tier 2 | One, agent, today |
| Agent | 2 | alreadyRouted | Tier 2 | One, agent, today |
| Tier 2 | 1 | alreadyRouted | Tier 2 | None |

The last two scenarios return the same message. Only one should create a Task during the scenario. A test checking just the response could let a duplicate call slip through.

## Follow a click through Salesforce

The [Lightning panel](force-app/main/default/lwc/caseHandoffPanel/caseHandoffPanel.js) passes the record ID to [Apex](force-app/main/default/classes/CaseHandoff.cls). Apex locks the Case and reads its current state. Someone may have changed ownership since the page loaded. Closed Cases take precedence, followed by Cases already in Tier 2, ownership and priority.

For an eligible Case, Apex links a Task through WhatId, assigning the original owner and today’s date. It then transfers the Case in the same transaction. An unhandled transfer failure rolls back the Task. User-mode operations enforce record and field access. The button disables while the request is pending.

The repeat test makes sequential calls. It does not simulate competing database transactions. Once a Case returns to an agent, another escalation counts as a new handoff. A team wanting one callback per incident would need a durable way to identify that incident.

## Make a real regression visible

Run the [validation command](README.md#validate-without-changing-an-org). In a disposable copy change the Task due date from `Date.today()` to `Date.today().addDays(1)`. Leave the table untouched and validate again. In a trial run the urgent scenario reported December 20 as expected and December 21 as actual. The Case transfer alone would have looked correct.

The [Apex runner](force-app/main/default/classes/CaseHandoffTest.cls) resolves symbolic owners to Salesforce IDs, inserts Cases together, runs the action and queries the saved records with their Tasks. It checks the original status and priority alongside the final owner, callback count, assignee and deadline. The [Lightning tests](force-app/main/default/lwc/caseHandoffPanel/__tests__/caseHandoffPanel.test.js) separately check what agents see when a request fails or they switch Cases.

## Change the policy deliberately

Suppose a supervisor proposes next-day callbacks. Does that mean tomorrow or the next business day? A Friday handoff makes the distinction concrete. The table supports tomorrow as a calendar day. Business hours and holidays would require a calendar fixture and additional examples.

Review the revised rows first. Run them against the old behavior, then change the action and Lightning copy. Keep runner edits separate so reviewers can see whether the new expectation was enforced. The [agent skill](.agents/skills/salesforce-tests-as-data/SKILL.md) carries this approach into other Salesforce projects.

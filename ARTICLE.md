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

For an eligible Case, Apex links a Task through WhatId, assigning the original owner and today’s date. It then transfers the Case in the same transaction. A savepoint lets Apex undo the Task even if another Apex caller catches the transfer error. User-mode operations enforce record and field access. The button disables while the request is pending.

The repeat test makes sequential calls. It does not simulate competing database transactions. Once a Case returns to an agent, another escalation counts as a new handoff. A team wanting one callback per incident would need a durable way to identify that incident.

## Make a real regression visible

Run the [validation command](README.md#validate-without-changing-an-org). In a disposable copy change the Task due date from `Date.today()` to `Date.today().addDays(1)`. Leave the table untouched and validate again. In a trial run the urgent scenario reported December 20 as expected and December 21 as actual. The Case transfer alone would have looked correct.

The [Apex runner](force-app/main/default/classes/CaseHandoffTest.cls) resolves symbolic owners to Salesforce IDs, creates one Case per test method, runs the action and queries the saved Case and its Tasks. It checks the original status and priority alongside the final owner, callback count, assignee and deadline. The [Lightning tests](force-app/main/default/lwc/caseHandoffPanel/__tests__/caseHandoffPanel.test.js) separately check what agents see when a request fails or they switch Cases.

## Checks that belong outside the table

The table answers a support question. Three platform questions need their own fixtures.

**Can the acting user perform the handoff?** The [access tests](force-app/main/default/classes/CaseHandoffAccessTest.cls) run the action as a Standard User with the class permission set and as a Minimum Access user without Case read access. The latter is different from the other-team row, where the caller can see the Case but does not own it. Direct Apex calls exercise user-mode data access. Verify Lightning class access and org-specific sharing separately in the app.

**What happens to a list of Cases?** The [bulk test](force-app/main/default/classes/CaseHandoffBulkTest.cls) submits 100 High and 100 Medium Cases in one call. It matches Tasks to Case IDs, so two callbacks on one Case and none on another cannot pass by balancing the total. It measures queries and DML around the action alone. A 201st ID exceeds this API’s own limit.

**Can a failed handoff leave a misleading Task?** The [rollback test](force-app/main/default/classes/CaseHandoffFailureTest.cls) passes an invalid destination to the internal routing method. Salesforce accepts the callback inserts, then rejects the owner change. The test catches the error and queries both Cases and their Tasks before the test transaction ends. Removing the rollback in a disposable copy exposed a leftover callback. Moving the due date one day ahead also failed the urgent and repeat-click methods independently.

This structure follows Salesforce’s [What to Test in Apex](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/connectapi/apex_testing_what.htm) and [permission testing guidance](https://trailhead.salesforce.com/content/learn/modules/apex-testing-write-unit-tests/create-specialized-tests). The CSV remains the place to review business decisions. Apex fixtures handle identities, limits and database failures.

## Change the policy deliberately

Suppose a supervisor proposes next-day callbacks. Does that mean tomorrow or the next business day? A Friday handoff makes the distinction concrete. The table supports tomorrow as a calendar day. Business hours and holidays would require a calendar fixture and additional examples.

Review the revised rows first. Run them against the old behavior, then change the action and Lightning copy. Keep runner edits separate so reviewers can see whether the new expectation was enforced. The [agent skill](.agents/skills/salesforce-tests-as-data/SKILL.md) carries this approach into other Salesforce projects.

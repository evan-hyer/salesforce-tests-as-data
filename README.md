# Relay | LTE credits in Salesforce

Give support agents a quote for one outage from a Lightning app or record page. The sample uses a fictional policy and performs no DML. All values are USD. No customer records are needed.

[Read the article](ARTICLE.md) · [Review the examples](force-app/main/default/staticresources/RelayExamples.resource)

## Try it in a development org

Use Salesforce CLI and an API 67.0-compatible scratch org or sandbox. Replace relay-dev with the alias for your authorized development org.

    sf project deploy start --source-dir force-app --target-org relay-dev --test-level RunSpecifiedTests --tests RelayExamplesTest --wait 20
    sf org assign permset --name RelayAgent --target-org relay-dev
    sf apex run test --tests RelayExamplesTest --target-org relay-dev --result-format human --wait 10

Expect one Apex test method exercising all 14 rows. In Lightning App Builder, add Relay LTE Credit to an app page, save and activate it for your test user. Calculate with the defaults ($50 and 240 minutes) and expect $12.50. Check scheduled maintenance and calculate again for $0.

## Policy

Accept 1–100000 cents and 0–44640 whole minutes. Reject invalid inputs before considering maintenance. Scheduled work and unplanned outages below an hour earn zero. Pay 10% from minute 60 and 25% from minute 240. Round half cents up and limit the credit to $20.

The static resource is plain CSV with no quoting. Use unique identifiers. The invalid reason expects an AuraHandledException. Never include subscriber data in the resource. Before production use, add incident verification, authorization for any billing actions and duplicate prevention.

[Explore the .NET implementation](https://github.com/evan-hyer/dotnet-tests-as-data) of the same 14 examples.

## Reuse the agent skill

Copy the entire [salesforce-tests-as-data](.agents/skills/salesforce-tests-as-data/SKILL.md) folder into `.agents/skills/salesforce-tests-as-data/` in your own repository. Open a new Codex session there and try this prompt.

> Use $salesforce-tests-as-data to test our shipping policy. Standard delivery costs $5.99 below $50 and is free at $50 or more. Local pickup always wins. Check both the amount and reason, show a failing boundary case, then rerun the clean suite.

The skill works independently of Relay. It guides the agent through choosing a test boundary, writing reviewable examples, running them and checking that a deliberate defect is detected.

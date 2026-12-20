# Test a Salesforce credit decision without creating a single Case

A support agent opens a Case. A subscriber is asking about four hours of lost LTE service. The agent needs to know whether that fourth hour moves the customer from a 10% credit to 25%. Creating an Account, a Contact and a Case in a test would bury the decision under setup work.

[Matteo Vaccari’s Tests as data](https://martinfowler.com/articles/tests-as-data.html) suggests putting the customer’s examples where reviewers can read them directly. In this Salesforce project, the same file that a billing lead can review in GitHub deploys as a static resource.

## Start with two nearly identical quotes

From [RelayExamples](force-app/main/default/staticresources/RelayExamples.resource), compare the two rows around the cap.

    exact-cap,8000,240,false,extended,2000
    above-cap,8004,240,false,capped,2000

The first customer pays $80. A quarter is exactly $20. The second pays $80.04. A quarter is $20.01, so the cap removes a cent. Both see $20, yet only the second agent should explain that the maximum reduced the quote. An assertion on the amount alone would miss that distinction.

## Test the method Lightning calls

RelayExamplesTest reads the resource once, checks the header and case names, then calls RelayController.calculate for every row. It compares the reason and integer cents. An invalid row must trigger the handled exception. Unexpected exceptions fail the test. There is no HTTP status column because this boundary is an Apex method.

Try changing the cap comparison in RelayController from `> 2000` to `>= 2000`. Run the deployment command in the [README](README.md) against a disposable development org. Expect exact-cap to report extended versus capped. Restore the original comparison and deploy again.

## Keep the review honest

Ask an AI assistant to refactor only the controller. Inspect the resource and test class diff separately if either changes. For an actual policy revision, have support propose the affected rows first. Run them against the prior rule to confirm the intended difference. Require review for the resource and harness in your repository rules.

An Apex test cannot prove that a user has class access or that the Lightning component formats cents correctly. Sign in as a test agent, calculate the default quote and then edit its duration. Check that the old quote disappears. If the app later posts credits, add a separate scenario that submits the same incident twice and checks the resulting billing records.

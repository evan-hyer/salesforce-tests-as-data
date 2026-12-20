@IsTest
private class RelayExamplesTest {
    @IsTest static void checkPolicy() {
        StaticResource examples = [SELECT Body FROM StaticResource WHERE Name = 'RelayExamples' LIMIT 1];
        List<String> rows = examples.Body.toString().trim().split('\\r?\\n');
        Assert.areEqual('case,feeCents,minutes,planned,reason,creditCents', rows.remove(0));
        Assert.isTrue(rows.size() > 0);
        Set<String> names = new Set<String>();
        for (String row : rows) {
            List<String> cells = row.split(',');
            Assert.areEqual(6, cells.size(), row);
            String label = cells[0];
            Assert.isTrue(String.isNotBlank(label) && names.add(label), row);
            Assert.isTrue(cells[3] == 'true' || cells[3] == 'false', label);
            Integer fee = Integer.valueOf(cells[1]);
            Integer duration = Integer.valueOf(cells[2]);
            RelayQuote result;
            try {
                result = RelayController.calculate(fee, duration, Boolean.valueOf(cells[3]));
            } catch (AuraHandledException ex) {
                Assert.areEqual('invalid', cells[4], label);
                Assert.areEqual('0', cells[5], label);
                continue;
            }
            Assert.areNotEqual('invalid', cells[4], label);
            Assert.areEqual(cells[4], result.reason, label);
            Assert.areEqual(Integer.valueOf(cells[5]), result.creditCents, label);
        }
    }
}

public with sharing class RelayController {
    @AuraEnabled(cacheable=true)
    public static RelayQuote calculate(Integer feeCents, Integer minutes, Boolean planned) {
        if (feeCents == null || feeCents < 1 || feeCents > 100000 ||
            minutes == null || minutes < 0 || minutes > 44640 || planned == null) {
            throw new AuraHandledException('Check the monthly fee and outage duration.');
        }
        if (planned) return new RelayQuote('maintenance', 0);
        if (minutes < 60) return new RelayQuote('belowMinimum', 0);

        Decimal rate = minutes >= 240 ? 0.25 : 0.10;
        Integer cents = (feeCents * rate).setScale(0, RoundingMode.HALF_UP).intValue();
        if (cents > 2000) return new RelayQuote('capped', 2000);
        return new RelayQuote(rate == 0.25 ? 'extended' : 'standard', cents);
    }
}

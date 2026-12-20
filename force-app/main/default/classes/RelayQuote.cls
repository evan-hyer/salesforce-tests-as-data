public class RelayQuote {
    @AuraEnabled public String reason { get; set; }
    @AuraEnabled public Integer creditCents { get; set; }

    public RelayQuote(String reason, Integer creditCents) {
        this.reason = reason;
        this.creditCents = creditCents;
    }
}

public with sharing class OrderAccountDetailsController {
    
    @AuraEnabled(cacheable=true)
    public static ChildAccWrapper getChildAccount(Id recordId) {

        Order ord = [
            SELECT Id, Opportunity.Account.Id, Opportunity.Account.Name
            FROM Order
            WHERE Id = :recordId
            LIMIT 1
        ];

        ChildAccWrapper w = new ChildAccWrapper();
        w.childAccountId = ord.Opportunity != null && ord.Opportunity.Account != null 
                            ? ord.Opportunity.Account.Id 
                            : null;
        w.childAccountName = ord.Opportunity != null && ord.Opportunity.Account != null 
                            ? ord.Opportunity.Account.Name 
                            : '—';

        return w;
    }

    public class ChildAccWrapper {
        @AuraEnabled public Id childAccountId {get; set;}
        @AuraEnabled public String childAccountName {get; set;}
    }
}
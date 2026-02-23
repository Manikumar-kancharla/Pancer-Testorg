trigger OppLineItemSplitTrigger on OpportunityLineItem (before insert, before update) {
    System.debug('### OppLineItemSplitTrigger started for ' + Trigger.new.size() + ' records ###');
    
    for(OpportunityLineItem oli : Trigger.new) {
        if(oli.Detailed_Description__c != null) {
            System.debug('Processing OpportunityLineItem Id: ' + oli.Id + ', Detailed_Description__c length: ' + oli.Detailed_Description__c.length());
            oli = OppLineItemSplitter.splitDetailedDescription(oli);
        } else {
            System.debug('OpportunityLineItem Id: ' + oli.Id + ' has no Detailed_Description__c, skipping split.');
        }
    }
    
    System.debug('### OppLineItemSplitTrigger finished ###');
}
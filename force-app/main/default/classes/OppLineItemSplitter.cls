public class OppLineItemSplitter {

    public static OpportunityLineItem splitDetailedDescription(OpportunityLineItem oli) {

        System.debug('--- splitDetailedDescription START for OpportunityLineItem Id: ' + oli.Id + ' ---');

        // Max lengths: Lines 1–4 = 38, Paras 1–3 = 150
        Integer[] maxLengths = new Integer[]{38, 38, 38, 38, 150, 150, 150};

        // Initialize fields
        oli.Additional_Description_Line_1__c = '';
        oli.Additional_Description_Line_2__c = '';
        oli.Additional_Description_Line_3__c = '';
        oli.Additional_Description_Line_4__c = '';
        oli.Additional_Description_Para_1__c = '';
        oli.Additional_Description_Para_2__c = '';
        oli.Additional_Description_Para_3__c = '';

        if (String.isBlank(oli.Detailed_Description__c)) {
            System.debug('Detailed_Description__c is blank. Nothing to split.');
            return oli;
        }

        // Clean text: remove HTML tags and normalize spaces
        String allText = oli.Detailed_Description__c.replaceAll('<[^>]+>', '').replace('\r','').replace('\n',' ').trim();
        System.debug('Cleaned Detailed_Description__c: ' + allText);

        Integer startIdx = 0;

        for (Integer i = 0; i < 7; i++) {
            if (String.isBlank(allText)) break;

            Integer maxLen = maxLengths[i];

            // Take up to maxLen but cut at last space before limit
            String part;
            if (allText.length() <= maxLen) {
                part = allText;
                allText = '';
            } else {
                Integer lastSpace = allText.substring(0, maxLen).lastIndexOf(' ');
                if (lastSpace <= 0) lastSpace = maxLen; // no space found, force cut
                part = allText.substring(0, lastSpace).trim();
                allText = allText.substring(part.length()).trim();
            }

            switch on i {
                when 0 { oli.Additional_Description_Line_1__c = part; System.debug('Line 1: ' + part); }
                when 1 { oli.Additional_Description_Line_2__c = part; System.debug('Line 2: ' + part); }
                when 2 { oli.Additional_Description_Line_3__c = part; System.debug('Line 3: ' + part); }
                when 3 { oli.Additional_Description_Line_4__c = part; System.debug('Line 4: ' + part); }
                when 4 { oli.Additional_Description_Para_1__c = part; System.debug('Para 1: ' + part); }
                when 5 { oli.Additional_Description_Para_2__c = part; System.debug('Para 2: ' + part); }
                when 6 { oli.Additional_Description_Para_3__c = part; System.debug('Para 3: ' + part); }
            }
        }

        if (!String.isBlank(allText)) {
            System.debug('Remaining text not captured in fields: ' + allText);
        }

        System.debug('--- splitDetailedDescription END for OpportunityLineItem Id: ' + oli.Id + ' ---');
        return oli;
    }
}
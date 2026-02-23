@isTest
public class ProductNameComparatorTest {

    @isTest
    static void testCompareByProductName() {
        Id stdPricebookId = Test.getStandardPricebookId();

        // Step 2: Create products
        Product2 red = new Product2(Name='BLUE TECH PVC SINGLE CABLE - RED 1.5MM2', IsActive=true);
        Product2 green = new Product2(Name='BLUE TECH PVC SINGLE CABLE - GREEN 2.5MM2', IsActive=true);
        insert new List<Product2>{ red, green };

        // Step 3: Create pricebook entries
        PricebookEntry redEntry = new PricebookEntry(Product2Id=red.Id, UnitPrice=100, Pricebook2Id=stdPricebookId, IsActive=true);
        PricebookEntry greenEntry = new PricebookEntry(Product2Id=green.Id, UnitPrice=200, Pricebook2Id=stdPricebookId, IsActive=true);
        insert new List<PricebookEntry>{ redEntry, greenEntry };

        // Step 4: Get record type
        RecordType oppRT;
        List<RecordType> rts = [SELECT Id FROM RecordType WHERE SObjectType='Opportunity' AND Name='Single_Order' LIMIT 1];
        if (!rts.isEmpty()) oppRT = rts[0];
        else oppRT = [SELECT Id FROM RecordType WHERE SObjectType='Opportunity' LIMIT 1];

        // Step 5: Create opportunity
        Opportunity opp = new Opportunity(
            Name='Sp Enq 46',
            StageName='Pricing',
            CloseDate=Date.today().addDays(10),
            RecordTypeId=oppRT.Id,
            Division__c='WE' // Agro Engineering
        );
        insert opp;

        // Step 6: Create opportunity line items
        OpportunityLineItem oliRed = new OpportunityLineItem(OpportunityId=opp.Id, Product2Id=red.Id, PricebookEntryId=redEntry.Id, Quantity=1, UnitPrice=100);
        OpportunityLineItem oliGreen = new OpportunityLineItem(OpportunityId=opp.Id, Product2Id=green.Id, PricebookEntryId=greenEntry.Id, Quantity=1, UnitPrice=200);

        // Step 7: Product map
        Map<Id, Product2> productMap = new Map<Id, Product2>{ red.Id => red, green.Id => green };

        // Step 8: Compare and verify
        ProductNameComparator comparator = new ProductNameComparator(productMap);
        Integer result = comparator.compare(oliRed, oliGreen);
        System.assert(result > 0, 'Green product should come before Red alphabetically');

        // Step 9: Sorting behavior
        List<sObject> lineItems = new List<sObject>{ oliRed, oliGreen };
        lineItems.sort(comparator);

        OpportunityLineItem first = (OpportunityLineItem)lineItems[0];
        System.assertEquals(green.Id, first.Product2Id, 'GREEN should be first after sorting');

        // Step 10: Null-safe comparison
        OpportunityLineItem nullOli1 = new OpportunityLineItem();
        OpportunityLineItem nullOli2 = new OpportunityLineItem();
        System.assertEquals(0, comparator.compare(nullOli1, nullOli2), 'Null Product2Ids should return 0');
    }
}
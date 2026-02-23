@isTest
public class OppLineItemSplitTriggerTest {

    @testSetup
    static void setupData() {
        // Get standard pricebook
        Id stdPricebookId = Test.getStandardPricebookId();

        // Create Products
        Product2 red = new Product2(
            Name = 'BLUE TECH PVC SINGLE CABLE - RED 1.5MM2',
            ProductCode = 'BLUETECH1.5SRD',
            Division__c = 'EOA', // Electrical & Airconditioning (API value)
            IsActive = true
        );
        Product2 green = new Product2(
            Name = 'BLUE TECH PVC SINGLE CABLE - GREEN 2.5MM2',
            ProductCode = 'BLUETECH2.5SGN',
            Division__c = 'EOA',
            IsActive = true
        );
        insert new List<Product2>{ red, green };

        // Create Pricebook Entries
        List<PricebookEntry> pbes = new List<PricebookEntry>{
            new PricebookEntry(Product2Id = red.Id, UnitPrice = 100, Pricebook2Id = stdPricebookId, IsActive = true),
            new PricebookEntry(Product2Id = green.Id, UnitPrice = 150, Pricebook2Id = stdPricebookId, IsActive = true)
        };
        insert pbes;

        // Create Opportunity
        RecordType oppRT = [SELECT Id FROM RecordType WHERE SObjectType = 'Opportunity' LIMIT 1];
        Opportunity opp = new Opportunity(
            Name = 'Sp Enq 46',
            StageName = 'Pricing',
            CloseDate = Date.today().addDays(10),
            RecordTypeId = oppRT.Id,
            Division__c = 'WE' // Agro Engineering API name (per your org)
        );
        insert opp;
    }
/*
    @isTest
    static void testInsertWithDetailedDescription() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        PricebookEntry redPBE = [SELECT Id, Product2Id FROM PricebookEntry WHERE UnitPrice = 100 LIMIT 1];

        // Create OLI with detailed description
        String longDesc = 'This is a very long detailed description meant to test the splitting logic of the OppLineItemSplitter class. ' +
                          'It should correctly populate multiple Additional Description fields and trim as needed for each section.';

        OpportunityLineItem oli = new OpportunityLineItem(
            OpportunityId = opp.Id,
            Product2Id = redPBE.Product2Id,
            PricebookEntryId = redPBE.Id,
            Quantity = 1,
            UnitPrice = 100,
            Detailed_Description__c = longDesc
        );

        Test.startTest();
        insert oli;
        Test.stopTest();

        // Verify that the record was processed correctly
        OpportunityLineItem inserted = [
            SELECT Id, Detailed_Description__c,
                   Additional_Description_Line_1__c,
                   Additional_Description_Line_2__c,
                   Additional_Description_Para_1__c
            FROM OpportunityLineItem WHERE Id = :oli.Id
        ];

        System.assertNotEquals(null, inserted.Additional_Description_Line_1__c, 'Line 1 should be populated');
        System.assert(inserted.Additional_Description_Line_1__c.length() <= 38, 'Line 1 should respect the max length limit');
        System.assertNotEquals(null, inserted.Additional_Description_Para_1__c, 'At least one paragraph field should be filled');
    }
*/
    @isTest
    static void testInsertWithoutDetailedDescription() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        PricebookEntry greenPBE = [SELECT Id, Product2Id FROM PricebookEntry WHERE UnitPrice = 150 LIMIT 1];

        // OLI without description
        OpportunityLineItem oli = new OpportunityLineItem(
            OpportunityId = opp.Id,
            Product2Id = greenPBE.Product2Id,
            PricebookEntryId = greenPBE.Id,
            Quantity = 1,
            UnitPrice = 150
        );

        Test.startTest();
        insert oli;
        Test.stopTest();

        OpportunityLineItem inserted = [SELECT Id, Detailed_Description__c FROM OpportunityLineItem WHERE Id = :oli.Id];
        System.assertEquals(null, inserted.Detailed_Description__c, 'No detailed description should remain null');
    }

 /*@isTest
static void testUpdateTrigger() {
    // Fetch any existing OLI (we created one with detailed description earlier)
    List<OpportunityLineItem> allOlis = [SELECT Id, Detailed_Description__c FROM OpportunityLineItem LIMIT 50];
    OpportunityLineItem oli = null;
    for (OpportunityLineItem o : allOlis) {
        if (o.Detailed_Description__c != null) {
            oli = o;
            break;
        }
    }
    System.assertNotEquals(null, oli, 'At least one OLI with Detailed_Description__c should exist');

    // Update to simulate a new detailed description
    oli.Detailed_Description__c = 'Updated detailed text to test before update trigger logic.';

    Test.startTest();
    update oli;
    Test.stopTest();

    // Validate fields were repopulated
    OpportunityLineItem updated = [
        SELECT Id, Additional_Description_Line_1__c 
        FROM OpportunityLineItem 
        WHERE Id = :oli.Id
    ];
    System.assertNotEquals(null, updated.Additional_Description_Line_1__c, 'Updated OLI should reprocess and repopulate fields');
}
*/
}
public without sharing class CreateQuoteController 
{
    

@AuraEnabled
public static QuoteWrapper validateQuote(Id oppId, Boolean isDraft)
{
    System.debug('validateQuote: Opportunity Id: ' + oppId + ', isDraft: ' + isDraft);
    
    Opportunity opp = [
        SELECT Account.Name,
        Account.Customer_Account_Type__c,
         Bill_To_Address_1__c,
        Bill_To_Cash_Customer__c,
       Bill_To_Address_2__c,
       Bill_To_Address_3__c,
       Bill_To_Address_4__c,
               Bill_To_Address__c,
               Bill_To_Address__r.Street__c, 
               Bill_To_Address__r.City__c, 
               Bill_To_Address__r.State__c, 
               Bill_To_Address__r.Postal_Code__c,
               Bill_To_Address__r.Country__c,    
               Quotation_Approved__c, StageName, RecordType.DeveloperName, Sold_To_Contact_ID__c
        FROM Opportunity 
        WHERE Id = :oppId
    ];
    
    // 🚫 Skip validation if this is a Draft Quote
    if (isDraft != true) {
        if (!opp.RecordType.DeveloperName.equalsIgnoreCase('Spare_Parts_Order') && 
            (opp.Quotation_Approved__c == FALSE || !opp.StageName.equalsIgnoreCase('Quotation')))
        {
            throw new AuraHandledException('Please submit pricing for approval before Create Quote.');
        }
        else if (opp.RecordType.DeveloperName.equalsIgnoreCase('Spare_Parts_Order') && 
                 !opp.StageName.equalsIgnoreCase('Quotation'))
        {
            throw new AuraHandledException('Please move to Quotation stage before Create Quote.');
        }
    }

    List<Quote> quotes = [SELECT Id FROM Quote WHERE OpportunityId = :opp.Id];
    QuoteWrapper quoteWrapper = new QuoteWrapper();        
    quoteWrapper.opp = opp;
    if(!quotes.isEmpty()) {            
        quoteWrapper.quoteId = quotes.get(0).Id;            
    }        
    return quoteWrapper;
}

@AuraEnabled
public static void createQuote(Id oppId, Quote qt, Map<String, Boolean> options, Boolean isDraft)
{
    Opportunity opp = [
    SELECT Id, Account.Name,  Account.Customer_Account_Type__c,Quotation_Approved__c, StageName, RecordType.DeveloperName,
           Bill_To_Address_1__c,
        Bill_To_Cash_Customer__c,
           Bill_To_Address_2__c,
           Bill_To_Address_3__c,
           Bill_To_Address_4__c,
           Bill_To_Address__c,
           Bill_To_Address__r.Street__c,
           Bill_To_Address__r.City__c,
           Bill_To_Address__r.State__c,
           Bill_To_Address__r.Postal_Code__c,
           Bill_To_Address__r.Country__c
    FROM Opportunity
    WHERE Id = :oppId
];


    // ✅ Skip validation for Draft Quotes
    if (isDraft != true) {
        if (!opp.RecordType.DeveloperName.equalsIgnoreCase('Spare_Parts_Order') && 
            (opp.Quotation_Approved__c == FALSE || !opp.StageName.equalsIgnoreCase('Quotation')))
        {
            throw new AuraHandledException('Please submit pricing for approval before Create Quote.');
        }
        else if (opp.RecordType.DeveloperName.equalsIgnoreCase('Spare_Parts_Order') && 
                 !opp.StageName.equalsIgnoreCase('Quotation'))
        {
            throw new AuraHandledException('Please move to Quotation stage before Create Quote.');
        }
    }


        Quote quote = new Quote();        
        
        //Get existing quote and update it instead of creating new quote to use the Quote PDF versioning feature.
        List<Quote> quotes = [SELECT Id, Quote_Version__c FROM Quote WHERE OpportunityId = :opp.Id];
        List<QuoteLineItem> quoteLines = new List<QuoteLineItem>();
        
        try {
        if (!quotes.isEmpty())
        {
            quote = quotes.get(0);
            //Delete existing quotes
            quoteLines = [SELECT Id FROM QuoteLineItem WHERE QuoteId = :quote.Id];   
            delete quoteLines;         
        }
        else {
            quote.Name = 'Quote for '+opp.Account.Name;
            quote.OpportunityId = opp.Id;
            quote.Quote_Version__c = 0;
            insert quote;
        }
        quote.ContactId = qt.ContactId;
        //quote.ExpirationDate = qt.ExpirationDate;
        quote.Customer_Ref_No__c  = qt.Customer_Ref_No__c;
     //   quote.Contact_Name__c  = qt.Contact_Name__c;
     if (opp.Account.Customer_Account_Type__c == 'Cash') {
    quote.Contact_Name__c =
        String.isNotBlank(qt.Contact_Name__c)
            ? qt.Contact_Name__c
            : opp.Bill_To_Cash_Customer__c;
} else {
    quote.Contact_Name__c = qt.Contact_Name__c;
}

        quote.Phone  = qt.Phone;
        quote.Fax  = qt.Fax;
            
            
 if (opp.Account.Customer_Account_Type__c == 'Credit') {
    quote.BillingStreet     = opp.Bill_To_Address__r.Street__c;
    quote.BillingCity       = opp.Bill_To_Address__r.City__c;
    quote.BillingState      = opp.Bill_To_Address__r.State__c;
    quote.BillingPostalCode = opp.Bill_To_Address__r.Postal_Code__c;
    quote.BillingCountry    = opp.Bill_To_Address__r.Country__c;
}
else {
    quote.BillingStreet     = opp.Bill_To_Address_1__c;
    quote.BillingPostalCode = opp.Bill_To_Address_2__c;
    quote.BillingCity       = opp.Bill_To_Address_3__c;
    quote.BillingState      = opp.Bill_To_Address_4__c;
}
	
            
            
         /*      // Prepopulate Billing Address from Opportunity.Account custom fields
quote.BillingStreet     = opp.Bill_To_Address_1__c;
quote.BillingPostalCode = opp.Bill_To_Address_2__c;
quote.BillingCity       = opp.Bill_To_Address_3__c;
quote.BillingState      = opp.Bill_To_Address_4__c;
quote.BillingCountry    =  qt.BillingCountry;// optional if you want standard country

       quote.BillingStreet = qt.BillingStreet;
        quote.BillingCity = qt.BillingCity;
        quote.BillingState = qt.BillingState;
        quote.BillingPostalCode = qt.BillingPostalCode;
        quote.BillingCountry = qt.BillingCountry;
      quote.ShippingStreet = qt.ShippingStreet;
        quote.ShippingCity = qt.ShippingCity;
        quote.ShippingState = qt.ShippingState;
        quote.ShippingPostalCode = qt.ShippingPostalCode;
        quote.ShippingCountry = qt.ShippingCountry;*/
        quote.Price_Validity__c = qt.Price_Validity__c;
        quote.Price_Validity_Other__c = qt.Price_Validity_Other__c ;
        quote.Delivery2__c = qt.Delivery2__c;
        quote.Delivery_Other__c = qt.Delivery_Other__c;
        quote.Payment_Method__c  = qt.Payment_Method__c;
        quote.Payment_Method_Other__c  = qt.Payment_Method_Other__c ;
        quote.Warranty_Period__c = qt.Warranty_Period__c;
        quote.Warranty_Period_Other__c  = qt.Warranty_Period_Other__c ;
        quote.Description = qt.Description;
        quote.Quote_Version__c = quote.Quote_Version__c+1;
        //quote.Payment_Terms_Days__c = qt.Payment_Terms_Days__c;

        // ✅ NEW: Set Draft Quote flag based on button type
        if (isDraft == true) {
            quote.Draft_Quote__c = true;
        } else {
            quote.Draft_Quote__c = false;
        }
        
        update quote;

        if (!opp.RecordType.DeveloperName.equalsIgnoreCase('Customised_Engineering_Solution'))
        {        
                List<OpportunityLineItem> olis = [
                    SELECT Id, Item_No__c, Description, Discount, PricebookEntryId, Product2Id, Product2.Name, Quantity, UnitPrice,ProductCode,
                                              Additional_Description_Line_1__c, Additional_Description_Line_2__c, Additional_Description_Line_3__c, Additional_Description_Line_4__c,
                           Additional_Description_Para_1__c, Additional_Description_Para_2__c, Additional_Description_Para_3__c, Detailed_Description__c,
                           Delivery__c, Description2__c, List_Price__c, Parts_Name_S_S__c, Parts_No_S_S__c, S_S__c, 
                       Sold_In_Packs__c, Total_List_Price__c, Total_Price_Discount__c, UOM__c,
                       SortOrder  // NEW: Fetch SortOrder to copy for sorting support
                    FROM OpportunityLineItem 
                    WHERE OpportunityId = :opp.Id 
                   // ORDER BY Product2.Name ASC
                   ORDER by Item_No__c ASC 
                // ORDER BY SortOrder ASC, Item_No__c ASC
                ];                
                System.debug('createQuote: Found OpportunityLineItems: ' + olis.size());
                System.debug('createQuote: OpportunityLineItems Data: ' + JSON.serializePretty(olis));
            
            Integer counter = 1;
            List<QuoteLineItem> qlis = new List<QuoteLineItem>();
            system.debug('olis '+olis);
            for (OpportunityLineItem oli : olis)
            {
                system.debug('oli.Id '+oli.Id);
                QuoteLineItem qli = new QuoteLineItem();
                qli.QuoteId = quote.Id;
             // qli.Description = oli.Description;
             // qli.Item_No__c = counter++;
                    
                                System.debug('OPTIONS: ' + JSON.serialize(options));
System.debug('OLI Id: ' + oli.Id + ', ProductCode: ' + oli.ProductCode + ', Detailed_Description__c: ' + oli.Detailed_Description__c);
    
   qli.Detailed_Description__c = (options.get('Show_Detailed_Description__c') == true && String.isNotBlank(oli.Detailed_Description__c)) 
    ? oli.Detailed_Description__c
    : null;


// Additional Description Lines
qli.Additional_Description_Line_1__c = options.get('Show_Additional_Descriptions__c') == true ? oli.Additional_Description_Line_1__c : null;
qli.Additional_Description_Line_2__c = options.get('Show_Additional_Descriptions__c') == true ? oli.Additional_Description_Line_2__c : null;
qli.Additional_Description_Line_3__c = options.get('Show_Additional_Descriptions__c') == true ? oli.Additional_Description_Line_3__c : null;
qli.Additional_Description_Line_4__c = options.get('Show_Additional_Descriptions__c') == true ? oli.Additional_Description_Line_4__c : null;

// Additional Paragraphs
qli.Additional_Description_Para_1__c = options.get('Show_Detailed_Paragraph__c') == true ? oli.Additional_Description_Para_1__c : null;
qli.Additional_Description_Para_2__c = options.get('Show_Detailed_Paragraph__c') == true ? oli.Additional_Description_Para_2__c : null;
qli.Additional_Description_Para_3__c = options.get('Show_Detailed_Paragraph__c') == true ? oli.Additional_Description_Para_3__c : null;

// Product code
qli.Coupled_Product_Code__c = (options.get('Show_Product_Code__c') == true && String.isNotBlank(oli.ProductCode)) ? oli.ProductCode : null;

    System.debug('Assigned QLI ProductCode: ' + qli.Coupled_Product_Code__c + ', Detailed_Description: ' + qli.Detailed_Description__c);

                qli.Discount = oli.Discount;
                qli.OpportunityLineItemId = oli.Id;
                qli.PricebookEntryId = oli.PricebookEntryId;
                qli.Product2Id = oli.Product2Id;
                qli.Quantity = oli.Quantity;
                qli.UnitPrice = oli.UnitPrice;
                qli.Item_No__c = oli.Item_No__c;
               //qli.Item_No__c = counter++;
              /*  qli.Additional_Description_Line_1__c = oli.Additional_Description_Line_1__c;
                qli.Additional_Description_Line_2__c = oli.Additional_Description_Line_2__c;
                qli.Additional_Description_Line_3__c = oli.Additional_Description_Line_3__c;
                qli.Additional_Description_Line_4__c = oli.Additional_Description_Line_4__c;
                qli.Additional_Description_Para_1__c = oli.Additional_Description_Para_1__c;
                qli.Additional_Description_Para_2__c = oli.Additional_Description_Para_2__c;
                qli.Additional_Description_Para_3__c = oli.Additional_Description_Para_3__c;  */
                
                qli.Delivery__c = oli.Delivery__c;
                qli.Description__c = oli.Description2__c;
                qli.List_Price__c = oli.List_Price__c;
                qli.Parts_Name_S_S__c = oli.Parts_Name_S_S__c;
                qli.Parts_No_S_S__c = oli.Parts_No_S_S__c;
                qli.S_S__c = oli.S_S__c;
                qli.Sold_in_Packs__c = oli.Sold_in_Packs__c;
                qli.Total_List_Price__c = oli.Total_List_Price__c;
                qli.Total_Price2__c = oli.Total_Price_Discount__c;
                qli.UOM__c = oli.UOM__c;

                qli.SortOrder = oli.SortOrder;  // NEW: Copy SortOrder to respect manual product sorting

                qlis.add(qli);
                
            }
            System.debug('createQuote: Inserting QuoteLineItems: ' + qlis.size());
            System.debug('createQuote: Inserting QuoteLineItems (with SortOrder mapping): '+ qlis);

            insert qlis;

System.debug('createQuote: Inserted QuoteLineItems: ' + qlis.size());
// ======== NEW LOGIC: Calculate Subtotal and SST ========
Decimal subtotal = 0;
Decimal totalSST = 0;

for (QuoteLineItem qli : qlis) {
    // subtotal = quantity × unit price
    Decimal lineSubtotal = (qli.Quantity != null && qli.UnitPrice != null)
        ? (qli.Quantity * qli.UnitPrice)
        : 0;

    subtotal += lineSubtotal;

    // fetch SST % from Product
    Decimal sstPercent = 0;
    if (qli.Product2Id != null) {
        Product2 prod = [SELECT Id, SST__c FROM Product2 WHERE Id = :qli.Product2Id LIMIT 1];
        sstPercent = (prod.SST__c != null) ? prod.SST__c : 0;
    }

    Decimal sstAmount = lineSubtotal * (sstPercent / 100);
    totalSST += sstAmount;
}

// update the quote with calculated subtotal & sst
quote.Subtotal_custom__c = subtotal;
quote.SST_Amount__c = totalSST;
quote.Total_With_SST__c = subtotal + totalSST;
update quote;

System.debug('Quote Subtotal: ' + subtotal + ', SST Amount: ' + totalSST);

        
        }
        else 
        { 
            List<Parent_Product__c> parentProducts = [
                    SELECT Name, Quantity__c, Unit_Price__c, Cost_Price__c, Description__c, Discount__c, Margin__c,
                                                      Additional_Description_Line_1__c, Additional_Description_Line_2__c, Additional_Description_Line_3__c, Additional_Description_Line_4__c,
                           Additional_Description_Para_1__c, Additional_Description_Para_2__c, Additional_Description_Para_3__c
                    FROM Parent_Product__c 
                    WHERE Enquiry__c = :opp.Id 
                    ORDER BY Name
                ];
                System.debug('createQuote: Found Parent Products: ' + parentProducts.size());
                System.debug('createQuote: Parent Products Data: ' + JSON.serializePretty(parentProducts));
            PricebookEntry pbe = [SELECT Product2Id FROM PricebookEntry WHERE Product2.Name = 'Coupled Parent'];
            List<QuoteLineItem> qlis = new List<QuoteLineItem>();
            for (Parent_Product__c parentProduct : parentProducts)
            {
                QuoteLineItem qli = new QuoteLineItem();
                qli.QuoteId = quote.Id;
                qli.Description = parentProduct.Description__c;
                qli.Discount = parentProduct.Discount__c;                
                qli.PricebookEntryId = pbe.Id;
                qli.Product2Id = pbe.Product2Id;
                qli.Quantity = parentProduct.Quantity__c;
                qli.UnitPrice = parentProduct.Unit_Price__c;
                qli.Parent_Product__c = parentProduct.Id;
                qli.Additional_Description_Line_1__c = parentProduct.Additional_Description_Line_1__c;
                qli.Additional_Description_Line_2__c = parentProduct.Additional_Description_Line_2__c;
                qli.Additional_Description_Line_3__c = parentProduct.Additional_Description_Line_3__c;
                qli.Additional_Description_Line_4__c = parentProduct.Additional_Description_Line_4__c;
                qli.Additional_Description_Para_1__c = parentProduct.Additional_Description_Para_1__c;
                qli.Additional_Description_Para_2__c = parentProduct.Additional_Description_Para_2__c;
                qli.Additional_Description_Para_3__c = parentProduct.Additional_Description_Para_3__c;
                qlis.add(qli);
            }
            insert qlis; 
        }
        
       /*
        {
                List<Parent_Product__c> parentProducts = [
                    SELECT Name, Quantity__c, Unit_Price__c, Cost_Price__c, Description__c, Discount__c, Margin__c,
                                                      Additional_Description_Line_1__c, Additional_Description_Line_2__c, Additional_Description_Line_3__c, Additional_Description_Line_4__c,
                           Additional_Description_Para_1__c, Additional_Description_Para_2__c, Additional_Description_Para_3__c
                    FROM Parent_Product__c 
                    WHERE Enquiry__c = :opp.Id 
                    ORDER BY Name
                ];
                System.debug('createQuote: Found Parent Products: ' + parentProducts.size());
                System.debug('createQuote: Parent Products Data: ' + JSON.serializePretty(parentProducts));
            PricebookEntry pbe = [SELECT Product2Id FROM PricebookEntry WHERE Product2.Name = 'Coupled Parent'];
            List<QuoteLineItem> qlis = new List<QuoteLineItem>();
            for (Parent_Product__c parentProduct : parentProducts)
            {
                QuoteLineItem qli = new QuoteLineItem();
                qli.QuoteId = quote.Id;
                qli.Description = parentProduct.Description__c;
                 System.debug('OPTIONS: ' + JSON.serialize(options));
//System.debug('OLI Id: ' + oli.Id + ', ProductCode: ' + oli.ProductCode + ', Detailed_Description__c: ' + oli.Detailed_Description__c);

//qli.Detailed_Description__c = (options.get('Show_Detailed_Description__c') == true && String.isNotBlank(oli.Detailed_Description__c)) 
   // ? parentProduct.Detailed_Description__c.replaceAll('<[^>]*>', '') // strips all HTML tags
   // : null;

// Additional Description Lines
qli.Additional_Description_Line_1__c = options.get('Show_Additional_Descriptions__c') == true ? parentProduct.Additional_Description_Line_1__c : null;
qli.Additional_Description_Line_2__c = options.get('Show_Additional_Descriptions__c') == true ? parentProduct.Additional_Description_Line_2__c : null;
qli.Additional_Description_Line_3__c = options.get('Show_Additional_Descriptions__c') == true ? parentProduct.Additional_Description_Line_3__c : null;
qli.Additional_Description_Line_4__c = options.get('Show_Additional_Descriptions__c') == true ? parentProduct.Additional_Description_Line_4__c : null;

// Additional Paragraphs
qli.Additional_Description_Para_1__c = options.get('Show_Detailed_Paragraph__c') == true ? parentProduct.Additional_Description_Para_1__c : null;
qli.Additional_Description_Para_2__c = options.get('Show_Detailed_Paragraph__c') == true ? parentProduct.Additional_Description_Para_2__c : null;
qli.Additional_Description_Para_3__c = options.get('Show_Detailed_Paragraph__c') == true ? parentProduct.Additional_Description_Para_3__c : null;

// Product code
//qli.Coupled_Product_Code__c = (options.get('Show_Product_Code__c') == true && String.isNotBlank(parentProduct.ProductCode)) ? pbe.ProductCode : null;
// Product code - static value for testing
//qli.Coupled_Product_Code__c = 'TEST-PRODUCT-CODE';

// Detailed Description - static value for testing
//qli.Detailed_Description__c = '<p>This is a test detailed description</p>';
                qli.Discount = parentProduct.Discount__c;                
                qli.PricebookEntryId = pbe.Id;
                qli.Product2Id = pbe.Product2Id;
                qli.Quantity = parentProduct.Quantity__c;
                qli.UnitPrice = parentProduct.Unit_Price__c;
                qli.Parent_Product__c = parentProduct.Id;
               // qli.Additional_Description_Line_1__c = parentProduct.Additional_Description_Line_1__c;
               // qli.Additional_Description_Line_2__c = parentProduct.Additional_Description_Line_2__c;
              //  qli.Additional_Description_Line_3__c = parentProduct.Additional_Description_Line_3__c;
               // qli.Additional_Description_Line_4__c = parentProduct.Additional_Description_Line_4__c;
             //   qli.Additional_Description_Para_1__c = parentProduct.Additional_Description_Para_1__c;
              //  qli.Additional_Description_Para_2__c = parentProduct.Additional_Description_Para_2__c;
               // qli.Additional_Description_Para_3__c = parentProduct.Additional_Description_Para_3__c;
                qlis.add(qli);
            }
            insert qlis; 
        }
    */
    
        insertQuoteTemplate(quote.Id, opp.Id, opp.RecordType.DeveloperName);
        }
        catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    
    @AuraEnabled
    public static List<LookupSearchResult> search(String q, String sObjectType, String iconName, String title, String subtitle, List<String> selectedIds)
    {
        Set<Id> proIds = new Set<Id>();
        List<sObject> newPansarPros = new List<sObject>();
        List<LookupSearchResult> searchResults = new List<LookupSearchResult>();
        system.debug('query '+q);
        List<sObject> results = Database.query(q);
        
        if(!results.isEmpty()){
            Schema.SObjectType qObjType = results[0].getSObjectType();
            system.debug('qObjType '+qObjType);
            
            system.debug('query Search '+q);
            Id pId;

            for (sObject result : results) 
            {
                if(String.valueOf(qObjType) == 'Contact') pId = result.id; else pId = (String)result.get('Sold_To_Contact_ID__c');
                searchResults.add(
                    new LookupSearchResult(
                        pId,
                        sObjectType,
                        iconName,
                        (String)result.get(title),
                        (String)result.get(subtitle)
                    )
                );
            }
        }
            return searchResults;
        
    }

@future(callout=true)
public static void insertQuoteTemplate(Id recordId, Id oppId, String recordTypeName) {
    try {
        System.debug('insertQuoteTemplate: Starting for Quote Id: ' + recordId + ', Opportunity Id: ' + oppId + ', Record Type: ' + recordTypeName);

        PageReference pdf = Page.StandardQuoteTemplate;
        pdf.getParameters().put('id', recordId);
        pdf.getParameters().put('attachPDF','true');
        Blob body;        

        try {
            if(!Test.isRunningTest())
                body = pdf.getContentAsPDF(); 
            else
                body = Blob.valueOf('TEST');
        }
        catch (VisualforceException e) {
            body = Blob.valueOf('Exception Hit!');
            System.debug(e.getMessage());
        }

        //Fetch quote details (including version)
        Quote quote = [
            SELECT Id, Name, Draft_Quote__c, Quote_Version__c 
            FROM Quote 
            WHERE Id = :recordId 
            LIMIT 1
        ];

        // Step Create QuoteDocument (as before)
        QuoteDocument qd = new QuoteDocument();
        qd.Document = body;
        qd.QuoteId = recordId;
        insert qd;

        // Step Retrieve ContentVersion safely
        Id quoteConVerDocumentId = [
            SELECT ContentVersionDocumentId
            FROM QuoteDocument 
            WHERE Id = :qd.Id
            LIMIT 1
        ].ContentVersionDocumentId;

        ContentVersion cv = [
            SELECT Id, Title, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :quoteConVerDocumentId
            LIMIT 1
        ];

        // Step Build versioned file name
        String versionSuffix = '_V' + String.valueOf(quote.Quote_Version__c);
        String fileName;

        if (quote.Draft_Quote__c == true) {
            fileName = 'Draft - ' + quote.Name + versionSuffix;
        } else {
            fileName = quote.Name + versionSuffix;
        }

        cv.Title = fileName;
        update cv;

        // Step Link file to Opportunity (same logic)
        ContentDocumentLink oppFile = new ContentDocumentLink();
        oppFile.ContentDocumentId = cv.ContentDocumentId;
        oppFile.ShareType = 'V';
        oppFile.Visibility = 'AllUsers';
        oppFile.LinkedEntityId = oppId;
        insert oppFile;

        System.debug('insertQuoteTemplate: File created and linked successfully with name: ' + fileName);
    }
    catch (Exception e) {
        System.debug('insertQuoteTemplate ERROR: ' + e.getMessage());
        throw new AuraHandledException(e.getMessage());
    }
}

    @InvocableMethod(label='Generate Quote PDF' description='Generates Quote PDF asynchronously givem Quote Id' category='Quote')
    public static void getAccountNames(List<ID> ids) 
    {
        for (Id quoteId : ids)
        {
	        insertQuoteTemplate(quoteId, null, null);   
        }        	
    }
            
    public class QuoteWrapper
    {
        @AuraEnabled
        public Id quoteId { get ; set; }
        @AuraEnabled
        public Opportunity opp { get; set; }
    }
    
}
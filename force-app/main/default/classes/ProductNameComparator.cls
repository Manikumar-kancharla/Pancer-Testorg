public class ProductNameComparator implements System.Comparator<sObject> {
    private Map<Id, Product2> productMap;

    public ProductNameComparator(Map<Id, Product2> productMap) {
        this.productMap = productMap;
    }

    public Integer compare(sObject a, sObject b) {
        String aName = '';
        String bName = '';

        if (a.get('Product2Id') != null && productMap.containsKey((Id)a.get('Product2Id'))) {
            aName = productMap.get((Id)a.get('Product2Id')).Name;
        }
        if (b.get('Product2Id') != null && productMap.containsKey((Id)b.get('Product2Id'))) {
            bName = productMap.get((Id)b.get('Product2Id')).Name;
        }

        // Apex doesn't have compareToIgnoreCase(), so use lowercase compare
        return aName.toLowerCase().compareTo(bName.toLowerCase());
    }
}
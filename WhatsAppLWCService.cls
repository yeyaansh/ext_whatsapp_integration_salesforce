// WhatsAppLWCService.apxc
public class WhatsAppLWCService {

    @AuraEnabled
    public static WA_Message__c getSingleMessage(String recordId, String customerPhone){
        return [SELECT Id, Name, Messages_Content__c, Message_Type__c, Customer_Name__c, Agent_Name__c, Outgoing__c,Media_URL__c, Media_Filename__c, Media_Type__c, CreatedDate
                FROM WA_Message__c
                WHERE Id =: recordId AND 
                Customer_Phone__c =: customerPhone
                Order By CreatedDate ASC
               ];
    }

    @AuraEnabled(cacheable= true)
    public static list<WA_Message__c> getAllMessage(String customerPhone){
        list<WA_Message__c> messageList = [select Id, Name, Messages_Content__c,Customer_Name__c,Customer_Phone__c, Agent_Name__c, 
                                           Outgoing__c,Media_Filename__c,Media_URL__c, Media_Type__c, Message_Type__c,CreatedDate from WA_Message__c where Customer_Phone__c =:customerPhone order by CreatedDate ASC];
        return messageList; 
    }
    
    @AuraEnabled
    public static WA_Message__c sendTextMessage(string messageContent , string ToPhone){
        WA_Message__c message = WhatsAppUtils.sendTextMessage(messageContent, ToPhone);
    message = [
        SELECT Id, Name, Messages_Content__c, Customer_Name__c, Customer_Phone__c,
               Agent_Name__c,Media_Filename__c, Outgoing__c, CreatedDate
        FROM WA_Message__c
        WHERE Id = :message.Id
    ];
        return message; 
    }
    
    @AuraEnabled
    public static String uploadFile(String fileName, String base64Data, String contentType) {
        System.debug('Uploading file: ' + fileName);
        try {
            ContentVersion cv = new ContentVersion();
            cv.VersionData = EncodingUtil.base64Decode(base64Data);
            cv.Title = fileName;
            cv.PathOnClient = fileName;
            insert cv;
            
            cv = [SELECT Id, Title, PathOnClient, ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
             System.debug('ContentVersion ID: ' + cv.Id);
             System.debug('ContentVersion Title: ' + cv.Title);
             System.debug('ContentDocumentId: ' + cv.ContentDocumentId);
            
            ContentDistribution cd = new ContentDistribution();
            cd.Name = fileName;
            cd.ContentVersionId = cv.Id;
            cd.PreferencesNotifyOnVisit = false;
            cd.PreferencesAllowViewInBrowser = true;
            cd.PreferencesAllowOriginalDownload = true;
            insert cd;
            
            cd = [SELECT Id,Name,ContentDownloadUrl, DistributionPublicUrl 
                  FROM ContentDistribution WHERE Id = :cd.Id];
                System.debug('ContentDistribution ID: ' + cd.Id);
                System.debug('ContentDistribution Name: ' + cd.Name);
                System.debug('Download URL: ' + cd.ContentDownloadUrl);
                System.debug('Public URL: ' + cd.DistributionPublicUrl);
            
            System.debug('File uploaded. Download URL: ' + cd.ContentDownloadUrl);
            return cd.ContentDownloadUrl;
        } catch(Exception e) {
            System.debug('File upload error: ' + e.getMessage());
            throw new AuraHandledException('File upload failed: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static WA_Message__c sendFileMessage(String fileUrl, String caption, String toPhone, String fileType, String fileName) {
        System.debug('Sending file via WhatsApp: ' + fileName);
        System.debug('Sending file via WhatsApp: ' + fileUrl);
        
        return WhatsAppUtils.sendFileMessage(toPhone, fileUrl, caption, fileType, fileName);
    }
    
    @AuraEnabled
public static void markMessageAsRead(String whatsAppMessageId) {
    WhatsAppUtils.markMessageAsRead(whatsAppMessageId);
}


}
// WhatsappWebhookHandler.apxc
@RestResource(urlMapping='/WAHook')
global without sharing class WhatsappWebhookHandler {
    
    @HttpGet
    global static void doGet(){
        system.debug('called');
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        system.debug('req' + req);
        if(req.params.get('hub.verify_token')=='<verification-token>'){
            res.ResponseBody = Blob.Valueof(req.params.get('hub.challenge'));
             system.debug('res' + res);
        }
    }
    
    
    
    @HttpPost
    global static void doPost(){
        system.debug('whatsapp message Request');

        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        res.addHeader('Content-type', 'application/json');
        string responseString = req.requestBody.toString();
        Map<String, String> headers = req.headers;
        
        string responseValid = validateWhatsAapSignature(req, responseString);
        
        if(responseValid == 'Signature_Verified'){
            system.debug(system.logginglevel.debug + 'Header response from whatsapp \n' + JSON.Serialize(headers));
            system.debug(system.logginglevel.debug + 'Response from Whatsaap \n' + responseString);
            string finalResponseString = responseString.replace('type','typex');
            WhatsappMessageHandler parentMessage = (WhatsappMessageHandler)JSON.deserialize(finalResponseString, WhatsappMessageHandler.class);
            list<WhatsappMessageHandler.entry> messageEntry = parentMessage.entry;
            if(messageEntry !=null && messageEntry.size()>0){
               WhatsappMessageHandler.entry entryMessage = messageEntry.get(0);
               List<WhatsappMessageHandler.changes> changeMessages = entryMessage.changes;
                if(changeMessages !=null && changeMessages.size()>0){
                    WhatsappMessageHandler.changes changeMessage = changeMessages.get(0);
                    
                    // Handle status updates first
                    if(changeMessage.value.statuses != null && changeMessage.value.statuses.size() > 0) {
                        for(WhatsappMessageHandler.statuses status : changeMessage.value.statuses) {
                            System.debug('Processing status update: ' + status.status + ' for message: ' + status.id);
                            
                            if(status.status == 'read') {
                                // Update message as read in Salesforce
                                List<WA_Message__c> messages = [SELECT Id FROM WA_Message__c 
                                                                WHERE Message_Id__c = :status.id LIMIT 1];
                                if(!messages.isEmpty()) {
                                    messages[0].Message_Status__c = 'Read';
                                    messages[0].Message_Read_Time__c = System.now();
                                    update messages[0];
                                    System.debug('Marked message as read: ' + status.id);
                                }
                            }
                            
                        }
                        
                        res.statusCode = 200;
                        res.responseBody = Blob.valueOf('{Success:true , event="StatusUpdate"}');
                        return;
                    }
                    
                    
                    
                    list<WhatsappMessageHandler.contacts> contactList = changeMessage.value.contacts;
                    list<WhatsappMessageHandler.messages> messagesList = changeMessage.value.messages;
                    WhatsappMessageHandler.metadata  metadata = changeMessage.value.metadata;
                    
                    WA_Message__c WA_mess = new WA_Message__c();
                    WA_mess.Bussiness_Phone_Number__c = metadata.display_phone_number != null ? metadata.display_phone_number : null;

                    /* create record in salesforce */
                    if(contactList!= null && contactList.size()>0){
                        WhatsappMessageHandler.contacts contact = contactList.get(0);
                        WA_mess.Customer_Name__c = contact.profile.name;
                        WA_mess.Customer_Phone__c = contact.wa_id;
                        string LeadID = createLeadRecord(contact.profile.name, contact.wa_id);
                        WA_mess.Lead__c = LeadID;
                    }
                    
                    if(messagesList!=null && messagesList.size()>0){
                        WhatsappMessageHandler.messages message = messagesList.get(0);
                        System.debug('Received message: ' + message);
                        
                        // Handle message content based on type
        if (message.typex == 'image' || message.typex == 'document') {
            String mediaId = (message.typex == 'image') ? message.image.id : message.document.id;
            String mimeType = (message.typex == 'image') ? message.image.mime_type : message.document.mime_type;
            String fileName = (message.typex == 'image') ? 'image_' + mediaId + '.jpg' : message.document.filename;
            
            // Download and save media
            String base64Data = downloadMedia(mediaId);
            if (base64Data != null) {
                String publicUrl = saveMediaToSalesforce(base64Data, fileName, mimeType);
                if (publicUrl != null) {
                    WA_mess.Media_URL__c = publicUrl;
                    WA_mess.Media_Type__c = mimeType;
                    WA_mess.Media_Filename__c = fileName;
                }
            }
        }
                        
                        //leadRec.Instagram_messages__c = message.text.body;

                        /* if message is an text */
                        WA_mess.Message_Id__c = message.id;
                        WA_mess.Message_Type__c= message.typex;
                        WA_mess.Message_Send_Time__c= system.now();
                        WA_mess.Messages_Content__c= message.text !=null ? message.text.body : null;

                        /* if message is an emoji */
                        WA_mess.Reaction__c = message.reaction !=null ? message.reaction.emoji : null;
                        WA_mess.Parent_Message_Id__c = message.reaction !=null ? message.reaction.message_id : null;
                     
                       /* if message is an Image */
                        WA_mess.ImageId__c = message.image !=null ? message.image.id : null;
                        WA_mess.ImageType__c = message.image !=null ? message.image.mime_type : null;
                        WA_mess.ImageSHA256__c = message.image !=null ? message.image.sha256 : null;

                       /* if message is a reply to the another message */

                       WA_mess.Parent_Message_Id__c = message.context !=null ? message.context.id : null;
                       
                       upsert WA_mess Message_Id__c;
                        
                        WA_Message_Event__e platformEvent = new WA_Message_Event__e();
                        platformEvent.Message_Id__c = WA_mess.id; // Salesforce ID
                        platformEvent.WhatsApp_Message_Id__c = WA_mess.Message_Id__c; // WhatsApp ID <-- ADD THIS
                        platformEvent.Customer_Phone__c = WA_mess.Customer_Phone__c;
                        Eventbus.publish(platformEvent);
                    }
                }
            }
        }
        else{
            res.responseBody = Blob.valueOf('{Success:false, event:"Unknown","Message:"' + responseValid + '"}');
            res.StatusCode = 401;
            return;
        }

        res.statusCode = 200;
        res.responseBody = Blob.valueOf('{Success:true , event="Success"}');
        system.debug('whatsapp message Request' + RestContext.request.requestBody.toString());
    }
    
    private static String downloadMedia(String mediaId) {
    try {
          System.debug('Getting media URL from WhatsApp for mediaId: ' + mediaId);

        // Get media URL from WhatsApp
        String endpoint = 'https://graph.facebook.com/v22.0/' + mediaId;
        HttpRequest req1 = new HttpRequest();
        req1.setEndpoint(endpoint);
        req1.setMethod('GET');
        req1.setHeader('Authorization', 'Bearer ' + System.Label.WhatsAppToken);
        HttpResponse res1 = new Http().send(req1);
          System.debug('Response from media URL endpoint: ' + res1.getBody());
        
      if (res1.getStatusCode() != 200) {
            System.debug('Failed to get media URL. Status Code: ' + res1.getStatusCode());
            return null;
        }
        
        Map<String, Object> responseMap = (Map<String, Object>)JSON.deserializeUntyped(res1.getBody());
        String mediaUrl = (String)responseMap.get('url');
        System.debug('Media download URL: ' + mediaUrl);

        HttpRequest req2 = new HttpRequest();
        req2.setEndpoint(mediaUrl);
        req2.setMethod('GET');
        req2.setHeader('Authorization', 'Bearer ' + System.Label.WhatsAppToken);
        HttpResponse res2 = new Http().send(req2);
        System.debug('Response status for media content download: ' + res2.getStatusCode());
        
       if (res2.getStatusCode() != 200) {
            System.debug('Failed to download media content. Status Code: ' + res2.getStatusCode());
            return null;
        }
        return EncodingUtil.base64Encode(res2.getBodyAsBlob());
    } catch (Exception e) {
        System.debug('Media download error: ' + e.getMessage());
        return null;
    }
}

public static String saveMediaToSalesforce(String base64Data, String fileName, String mimeType) {
    try {
         System.debug('Saving media to Salesforce. Filename: ' + fileName + ', MimeType: ' + mimeType);
          System.debug('Base64 Data Length: ' + base64Data.length());
        ContentVersion cv = new ContentVersion();
        cv.VersionData = EncodingUtil.base64Decode(base64Data);
        cv.Title = fileName;
        cv.PathOnClient = fileName;
        cv.FirstPublishLocationId = UserInfo.getUserId();
        insert cv;
        System.debug('Inserted ContentVersion with Id: ' + cv.Id);
        
        cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id];
         System.debug('Retrieved ContentDocumentId: ' + cv.ContentDocumentId);
        
        ContentDistribution cd = new ContentDistribution();
        cd.Name = fileName;
        cd.ContentVersionId = cv.Id;
        cd.PreferencesAllowViewInBrowser = true;
        cd.PreferencesAllowOriginalDownload = true;
        insert cd;
          System.debug('Inserted ContentDistribution with Id: ' + cd.Id);
        
        cd = [SELECT DistributionPublicUrl,ContentDownloadUrl FROM ContentDistribution WHERE Id = :cd.Id];
         System.debug('Public Download URL: ' + cd.ContentDownloadUrl);
         System.debug('Public preview  URL: ' + cd.DistributionPublicUrl);
        return cd.DistributionPublicUrl;
    } catch (Exception e) {
        System.debug('Media save error: ' + e.getMessage());
        return null;
    }
}


    private static string validateWhatsAapSignature(RestRequest req , String responseString){
        string response = '';
        system.debug('req ' + req + ' ' + 'responseString ' + responseString);
        Map<string, string> headers =  req.headers;
        system.debug('headers' + headers);        
        String WhatsAppSignature = headers.get('X-Hub-Signature-256');
        system.debug('WhatsAppSignature' + WhatsAppSignature);
        String WhatsAppPayload = req.requestBody.toString();
        String whatsAppSecretKey = System.Label.WhatsAppSecret;
        system.debug('whatsAppSecretKey' + whatsAppSecretKey);
        
        Blob signedPayload = crypto.generateMac('hmacSHA256',Blob.valueOf(WhatsAppPayload), Blob.valueOf(whatsAppSecretKey));
        
        string encodedPayLoad = 'sha256='+EncodingUtil.convertToHex(signedPayload);
        
        response = (encodedPayLoad == WhatsAppSignature) ? 'Signature_Verified' : 'Signature_Not_Verified';
         
        return response;
    }
    
    public static string createLeadRecord(String CustomerName, String CustomerPhone){
        string leadId = '';
        try{
            list<Lead> leadRecord = [select id,Name,Phone from Lead where Phone=:CustomerPhone];
            if(leadRecord.size() > 0){
                system.debug('Record exists');
                leadId = leadRecord[0].Id; 
            }
            else{
                system.debug('Record is not Exists');
                Lead leadRec = new Lead();
                leadRec.Phone = CustomerPhone;
                leadRec.LastName = CustomerName;
                //leadRec.Company = 'Unknown';
                leadRec.Enquiry_Method__c='WhatsApp';
                leadRec.Enquiry_Source__c = 'Direct';
                insert leadRec;
                leadId = leadRec.id;
                system.debug('Record Created');
            }
        }
        catch(exception ex){
            System.debug('Error is ' + ex.getMessage() + ' in line ' + ex.getLineNumber() + ' due to cause ' + ex.getCause());
        }
        return leadId;
    }

}
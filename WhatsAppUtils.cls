// WhatsAppUtils.apxc
public class WhatsAppUtils {
    
    public static WA_Message__c sendTextMessage(string messageContent , string ToPhone){
    String loggedInUser = UserInfo.getName();
    System.debug('Logged In User:' +loggedInUser);
    String endpointUrl;

    List<WhatsAppEndpoint__c> endpoints = [
        SELECT Endpoint_URL__c 
        FROM WhatsAppEndpoint__c 
        WHERE User_Name__c = :loggedInUser 
        LIMIT 1
    ];

    if (!endpoints.isEmpty()) {
        endpointUrl = endpoints[0].Endpoint_URL__c;
        System.debug('Eendpoint : ' + endpointUrl);
    } else {
        System.debug('No endpoint found for user: ' + loggedInUser);
        return null;
    }
        HttpRequest HttpReq = new HttpRequest();
        HttpReq.setEndPoint(endpointUrl);
        HttpReq.setMethod('POST');
        HttpReq.setHeader('Content-Type' ,'application/json');
        HttpReq.setHeader('Authorization' , 'Bearer ' + System.Label.WhatsAppToken);
        
        String MessageBody = '{'+
            '    "messaging_product": "whatsapp",    '+
            '    "recipient_type": "individual",'+
            '    "to": "'+ ToPhone +'",'+
            '    "type": "text",'+
            '    "text": {'+
            '        "preview_url": false,'+
            '        "body": "'+ messageContent +'"'+
            '    }'+
            '}';
        
        
        HttpReq.setBody(MessageBody);
        
        Http http = new http();
        WA_Message__c WA_mess = new WA_Message__c();
        try{
            HttpResponse response = http.send(HttpReq);
            
            if(response.getStatusCode() == 200){
                WhatsAppUtils responseFromWA = (WhatsAppUtils)JSON.deserialize(response.getBody(), WhatsAppUtils.class);
                
               // WA_Message__c WA_mess = new WA_Message__c();
                WA_mess.Messages_Content__c = messageContent;
                WA_mess.Customer_Phone__c = ToPhone;
                WA_mess.Outgoing__c = true;
                WA_mess.Agent_Name__c = UserInfo.getName();
                WA_mess.Message_Id__c = responseFromWA.messages.get(0).id;
                 WA_mess.Message_Send_Time__c = DateTime.now();
                
                upsert WA_mess Message_Id__c;
                System.debug('File message record created: ' + WA_mess.Id);
                 WA_mess = [
                SELECT Id, CreatedDate,Message_Send_Time__c, Messages_Content__c, Customer_Phone__c, 
                       Outgoing__c, Agent_Name__c, Message_Type__c, Media_URL__c, 
                       Media_Filename__c, Media_Type__c, Message_Id__c 
                FROM WA_Message__c 
                WHERE Id = :WA_mess.Id
            ];
                
            }
            
        }catch(Exception ex) {
        System.debug('Error: ' + ex.getMessage());
    }
    return WA_mess;       
    }
    
    public static WA_Message__c sendFileMessage(string toPhone, string fileUrl, string caption, string fileType, string fileName) {
        System.debug('Sending file message to: ' + toPhone);
        System.debug('File URL: ' + fileUrl + ' | Type: ' + fileType + ' | Name: ' + fileName);
        
    String loggedInUser = UserInfo.getName();
    System.debug('Logged In User:' + loggedInUser);
    String endpointUrl;

    List<WhatsAppEndpoint__c> endpoints = [
        SELECT Endpoint_URL__c 
        FROM WhatsAppEndpoint__c 
        WHERE User_Name__c = :loggedInUser 
        LIMIT 1
    ];

    if (!endpoints.isEmpty()) {
        endpointUrl = endpoints[0].Endpoint_URL__c;
        System.debug('Endpoint: ' + endpointUrl);
    } else {
        System.debug('No endpoint found for user: ' + loggedInUser);
        return null;
    }
        
        HttpRequest HttpReq = new HttpRequest();
        HttpReq.setEndPoint(endpointUrl);
        HttpReq.setMethod('POST');
        HttpReq.setHeader('Content-Type', 'application/json');
        HttpReq.setHeader('Authorization', 'Bearer ' + System.Label.WhatsAppToken);
        
        String type = 'document';
        if (fileType.startsWith('image/')) {
            type = 'image';
        }
        
        String messageBody = '{' +
            '"messaging_product": "whatsapp",' +
            '"recipient_type": "individual",' +
            '"to": "' + toPhone + '",' +
            '"type": "' + type + '",' +
            '"' + type + '": {' +
                '"link": "' + fileUrl + '",' +
                '"caption": "' + fileName + '"' +
            '}' +
        '}';
        
        HttpReq.setBody(messageBody);
        System.debug('File Message Body: ' + messageBody);
        
        Http http = new Http();
        WA_Message__c WA_mess = new WA_Message__c();
        
        try {
            HttpResponse response = http.send(HttpReq);
            System.debug('File API Response: ' + response.getBody());
            
            if(response.getStatusCode() == 200) {
                WhatsAppUtils responseFromWA = (WhatsAppUtils)JSON.deserialize(response.getBody(), WhatsAppUtils.class);
                
                WA_mess.Messages_Content__c = caption;
                WA_mess.Customer_Phone__c = toPhone;
                WA_mess.Outgoing__c = true;
                WA_mess.Agent_Name__c = UserInfo.getName();
                WA_mess.Message_Type__c = type;
                WA_mess.Media_URL__c = fileUrl;
                WA_mess.Media_Filename__c = fileName;
                WA_mess.Media_Type__c = fileType;
                WA_mess.Message_Id__c = responseFromWA.messages[0].id;
                WA_mess.Message_Send_Time__c = DateTime.now();
                
                upsert WA_mess Message_Id__c;
                WA_mess = [
                SELECT Id, CreatedDate, Message_Send_Time__c,
                Agent_Name__c, Customer_Phone__c, 
                Media_Filename__c, Media_Type__c, Media_URL__c, 
                Message_Id__c, Message_Type__c, Messages_Content__c, 
                Outgoing__c
                FROM WA_Message__c 
                WHERE Id = :WA_mess.Id
            ];
                System.debug('File message record created: ' + WA_mess.Id);
            }
        } catch(Exception ex) {
            System.debug('Error sending file: ' + ex.getMessage() + ' | ' + ex.getStackTraceString());
        }
        
        return WA_mess;
    }
    
    public static void markMessageAsRead(String whatsAppMessageId) {
    System.debug('Attempting to mark message as read. Message ID: ' + whatsAppMessageId);
    
    try {
        String loggedInUser = UserInfo.getName();
        List<WhatsAppEndpoint__c> endpoints = [
            SELECT Phone_Number_ID__c 
            FROM WhatsAppEndpoint__c 
            WHERE User_Name__c = :loggedInUser 
            LIMIT 1
        ];

        if (endpoints.isEmpty()) {
            System.debug('No endpoint found for user: ' + loggedInUser);
            return;
        }

        String phoneNumberId = endpoints[0].Phone_Number_ID__c;
        String endpoint = 'https://graph.facebook.com/v23.0/' + phoneNumberId + '/messages';
        
        HttpRequest httpReq = new HttpRequest();
        httpReq.setEndpoint(endpoint);
        httpReq.setMethod('POST');
        httpReq.setHeader('Content-Type', 'application/json');
        httpReq.setHeader('Authorization', 'Bearer ' + System.Label.WhatsAppToken);
        
        String requestBody = JSON.serialize(new Map<String, Object>{
            'messaging_product' => 'whatsapp',
            'status' => 'read',
            'message_id' => whatsAppMessageId
        });
        
        httpReq.setBody(requestBody);
        
        System.debug('Sending mark as read request to: ' + endpoint);
        System.debug('Request body: ' + requestBody);
        
        HttpResponse response = new Http().send(httpReq);
        System.debug('Response status: ' + response.getStatusCode());
        System.debug('Response body: ' + response.getBody());
    } catch(Exception e) {
        System.debug('Error marking message as read: ' + e.getMessage());
        System.debug('Stack trace: ' + e.getStackTraceString());
    }
}
    
    
    public String messaging_product;	
    public contacts[] contacts;
    public messages[] messages;
    class contacts {
        public String input;	
        public String wa_id;
    }
    class messages {
        public String id;	
    }
    
}
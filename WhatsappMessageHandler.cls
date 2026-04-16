// WhatsappMessageHandler.apxc
public class WhatsappMessageHandler {
    
    public entry[] entry;
    public class entry {
        public String id;	//1065932405557418
        public changes[] changes;
    }
    public class changes {
        public value value;
        public String field;	//messages
    }
    public class value {
        public String messaging_product;	//whatsapp
        public metadata metadata;
        public contacts[] contacts;
        public messages[] messages;
        public statuses[] statuses;
        
    }
    public class metadata {
        public String display_phone_number;	//917889107136
        public String phone_number_id;	//532780476596012
    }
    public class contacts {
        public profile profile;
        public String wa_id;	//916388330663
    }
    public class profile {
        public String name;	//Amritesh
    }
    public class messages {
    public context context;
    public String fromx;	//916388330663
    public String id;	//wamid.HBgMOTE2Mzg4MzMwNjYzFQIAEhggRThDODM5NTk5REZENjIwOTcyRjFGMTAzNDdENzY3NzcA
    public String timestamp;	//1743570107
    public text text;
    public String typex;
    public reaction reaction;
    public image image;
    public document document;
}

public class document {
    public String filename;
    public String mime_type;	
    public String id;
    public String sha256;
}
    public class context {
        public String fromx;	//916388330663
        public String id;	//wamid.HBgMOTE2Mzg4MzMwNjYzFQIAEhggNDE1RjBDNjBCOENDNTRDMEJFNTMxNzY3NzUyOEJDNkEA
    }
    public class text {
        public String body;	//Hell0 hai
        public Boolean preview_url;
    }
    
    public class reaction {
        public String message_id;	
        public String emoji;
    }

   public class Image {
        public String mime_type;	
        public String id;
        public String sha256;
    }
    public class statuses {
        public String id;
        public String status;
        public String timestamp;
        public String recipient_id;
         public errors[] errors;
    }
    public class errors {
        public String code;
        public String title;
        public String details;
    }
    
}
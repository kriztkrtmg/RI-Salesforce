public class RI_HttpHexFormBuilder {
    private final static string BOUNDARY = '----sfdc-multi-form';
    private String form ;
 
    public RI_HttpHexFormBuilder() {
        form = '';
    }
 
    public static RI_HttpHexFormBuilder build(){
        return new RI_HttpHexFormBuilder();
    }
 
    public static String getBoundary() {
        return BOUNDARY;
    }
  
    public static string getContentType() {
        return 'multipart/form-data; boundary="' + BOUNDARY + '"';
    }

    public static string getApplicationFormContentType() {
        return 'application/x-www-form-urlencoded';
    }
 
    private RI_HttpHexFormBuilder writeFooter(){
        this.form += EncodingUtil.convertToHex( Blob.valueOf( '--' + boundary + '--' ) );
        return this;
    }
    
    public RI_HttpHexFormBuilder writeParam( String key, String value ) {
        String body = '--' + BOUNDARY;
        body += '\r\nContent-Disposition: form-data; name="' + key + '";\r\n\r\n' + value + '\r\n';
        
        this.form += EncodingUtil.convertToHex( Blob.valueOf( body ) );
        return this;
    }
    
    public RI_HttpHexFormBuilder writeFile( String key, String fileName, String fileContent ){
        String mimeType = resolveMimeType(fileName);
 
        String content = '--' + BOUNDARY;
        content += '\r\nContent-Disposition: form-data; name="' + key + '"; filename="' + fileName + '";\r\nContent-Type: ' + mimeType + ';\r\n\r\n';
        content = EncodingUtil.convertToHex( Blob.valueOf( content ) );
 
        content += EncodingUtil.convertToHex( EncodingUtil.base64Decode( fileContent ) );
        content += EncodingUtil.convertToHex( Blob.valueOf( '\r\n' ) );
 
        this.form += content;
        return this;
    }
 
    public String getFormAsString() {
        this.writeFooter();
        return this.form;
    }
    
    public Blob getFormAsBlob() {
        return EncodingUtil.convertFromHex( this.getFormAsString() );
    }
 
    @TestVisible private static String resolveMimeType(String fileName) {
        String fileType = fileName.substringAfterLast('.');
        String mimeType = 'image/png';
        if (fileType.equalsIgnoreCase('png')) {
            mimeType = 'image/png';
        } else if (fileType.equalsIgnoreCase('jpeg') || fileType.equalsIgnoreCase('jpg')) {
            mimeType = 'image/jpg';
        } else if (fileType.equalsIgnoreCase('pgm')) {
            mimeType = 'image/x-portable-graymap';
        } else if (fileType.equalsIgnoreCase('ppm')) {
            mimeType = 'image/x-portable-pixmap';            
        } else if (fileType.equalsIgnoreCase('pdf')) {
            mimeType = 'application/pdf';            
        }
        return mimeType;
    }
}
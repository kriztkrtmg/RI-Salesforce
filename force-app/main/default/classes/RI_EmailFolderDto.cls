public without sharing class RI_EmailFolderDto implements Comparable {
	@AuraEnabled
	public String name { get; set; }
	@AuraEnabled
	public Id id { get; set; }

	public RI_EmailFolderDto(Id id,String name){
		this.id = id;
		this.name = name;
	}
	// for sorting
    public Integer compareTo(Object obj) {
        RI_EmailFolderDto other = (RI_EmailFolderDto)obj;
        //ascending order
		return this.name.compareTo(other.name);
    }
}
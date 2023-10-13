@SuppressWarnings( 'PMD.AvoidDeeplyNestedIfStmts, PMD.CognitiveComplexity' )
public class RI_QuoteSubmissionPayloadHelper {
    public static Object getValueFromPayload(Map<String, Object> payload, String acordPath){
        if(payload == null || payload.isEmpty() || String.isBlank(acordPath)){
            return null;
        }
        List<String> splitPath = acordPath.split('\\.');
        Map<String, Object> currentNode = payload;
        do {
            String currentNodeName = splitPath[0];
            if(splitPath.size()-1 > 0){
                splitPath.remove(0);
                if(currentNodeName.contains('[')){
                    // Array node
                    Object arrayNode;
                    if(currentNode.containsKey(currentNodeName.subStringBefore('['))){
                        arrayNode = currentNode.get(currentNodeName.subStringBefore('['));
                    }
                    Integer acordIndex = Integer.valueOf(currentNodeName.substringBetween('[', ']'));
                    if (arrayNode instanceof List<Map<String, Object>>){
                        List<Map<String, Object>> conversionObject = ( List<Map<String,Object>> ) arrayNode;
                        if (conversionObject.size()-1 >= acordIndex) {
                            currentNode = ( Map<String, Object> )conversionObject[acordIndex];
                        }
                    } else if (arrayNode instanceof List<Object>) {
                        List<Object> conversionObject = ( List<Object> ) arrayNode;
                        if (conversionObject.size()-1 >= acordIndex) {
                            currentNode = ( Map<String, Object> )conversionObject[acordIndex];
                        }
                    }
                }else{
                    //Map Node, navigate to the next node
                    if(currentNode.containsKey(currentNodeName)){
                        currentNode = ( Map<String, Object> )currentNode.get(currentNodeName);
                    }
                }
            }else{
                if(currentNode.containsKey(currentNodeName)){
                    return currentNode.get(currentNodeName);
                }else if(currentNodeName.contains('[')){
                    return currentNode.get(currentNodeName.subStringbefore('[')); //The last node is an array so return all of the elements in that array.
                }else{
                    currentNode = null;
                }
            }
        } while (currentNode != null);
        //No answer found return null
        return null;
    }
}
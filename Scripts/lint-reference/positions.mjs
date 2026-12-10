// markdownlint removes an initial BOM and reports UTF-16 ranges. Restore the
// original source coordinates and expand split surrogate endpoints to complete
// scalars, as required by GMSetzer's byte-range contract.
export function markdownlintPosition(source,finding){
 if(finding.column===null)return{line:finding.line,column:null,length:null};
 const text=source.split(/\r\n|\r|\n/)[finding.line-1]??'';
 let start=finding.column-1+(finding.line===1&&source.startsWith('\uFEFF')?1:0);
 let end=start+finding.length;
 const low=at=>at>0&&at<text.length&&text.charCodeAt(at)>=0xDC00&&text.charCodeAt(at)<=0xDFFF&&text.charCodeAt(at-1)>=0xD800&&text.charCodeAt(at-1)<=0xDBFF;
 if(low(start))start--;if(low(end))end++;
 return{line:finding.line,column:start+1,length:end-start};
}

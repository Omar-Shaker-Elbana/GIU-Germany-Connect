from pypdf import PdfReader
reader = PdfReader("project_details/milestone3.pdf")
text = []
for i,p in enumerate(reader.pages[:15]):
    t = p.extract_text() or ""
    text.append(f"=== PAGE {i+1} ===\n{t}")
open("_tmp_pdf.txt","w",encoding="utf-8").write("\n".join(text))
print("pages", len(reader.pages))

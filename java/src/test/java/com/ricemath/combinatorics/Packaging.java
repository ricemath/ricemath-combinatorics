package com.ricemath.combinatorics;

import java.nio.file.Files;
import java.nio.file.Path;
import javax.xml.XMLConstants;
import javax.xml.parsers.DocumentBuilderFactory;
import javax.xml.xpath.XPathFactory;
import org.w3c.dom.Document;

/** Offline checks for the Maven Central metadata and platform names. */
public final class Packaging {
    private Packaging() { }
    private static String value(Document document, String expression) throws Exception {
        return XPathFactory.newInstance().newXPath().evaluate(expression, document).trim();
    }
    private static void require(Document document, String expression, String expected) throws Exception {
        String actual = value(document, expression);
        if (!actual.equals(expected)) throw new AssertionError(expression + ": " + actual);
    }
    /** Check the POM or print the resource platform for the jar tool.
     * @param args "platform" prints the current platform
     * @throws Exception if metadata is invalid
     */
    public static void main(String[] args) throws Exception {
        if (args.length != 0 && args[0].equals("platform")) {
            System.out.println(NativeLibrary.platform());
            return;
        }
        var factory = DocumentBuilderFactory.newInstance();
        factory.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
        factory.setAttribute(XMLConstants.ACCESS_EXTERNAL_DTD, "");
        factory.setAttribute(XMLConstants.ACCESS_EXTERNAL_SCHEMA, "");
        Document pom = factory.newDocumentBuilder().parse(Path.of("java/pom.xml").toFile());
        require(pom, "/project/modelVersion", "4.0.0");
        require(pom, "/project/groupId", "com.ricemath");
        require(pom, "/project/artifactId", "ricemath-combinatorics");
        String version = Files.readString(Path.of("Cargo.toml")).lines()
            .filter(line -> line.startsWith("version = \"")).findFirst().orElseThrow()
            .split("\"")[1];
        require(pom, "/project/version", version);
        require(pom, "/project/url", "https://ricemath.com");
        require(pom, "count(/project/licenses/license)", "2");
        require(pom, "/project/licenses/license[1]/name", "MIT");
        require(pom, "/project/licenses/license[2]/name", "Apache-2.0");
        require(pom, "count(//dependencies/dependency)", "0");
        for (String field : new String[]{"name", "description", "developers/developer/id",
                "developers/developer/name", "scm/connection", "scm/developerConnection", "scm/url",
                "licenses/license[1]/url", "licenses/license[2]/url"}) {
            if (value(pom, "/project/" + field).isEmpty()) throw new AssertionError("Missing " + field);
        }
        for (String plugin : new String[]{"maven-source-plugin", "maven-javadoc-plugin"}) {
            require(pom, "count(/project/build/plugins/plugin[artifactId='" + plugin
                + "']/executions/execution/goals/goal)", "1");
        }
        require(pom, "/project/properties/maven.compiler.release", "22");
        System.out.println("Maven metadata ok; version " + version + "; no dependencies");
    }
}

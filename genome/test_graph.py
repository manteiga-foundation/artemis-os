"""Run separately with pySHACL; examples are fictional, not machine readings."""
import unittest
from pathlib import Path

from pyshacl import validate
from rdflib import RDF, RDFS, XSD, Graph, Namespace

HERE = Path(__file__).resolve().parent
A = Namespace('urn:artemis:os:')


class GraphTest(unittest.TestCase):
    def test_vocabulary(self):
        graph = Graph().parse(HERE / 'ontology.jsonld', format='json-ld')
        for relation in (A.about, A.evidence, A.confirmedBy, A.mustPreserve, A.supersedes,
                         A.builtBy, A.includes, A.implements, A.packages, A.presents,
                         A.verifiedBy, A.targets):
            self.assertIn((relation, RDF.type, RDF.Property), graph)
        for relation in graph.subjects(RDF.type, RDF.Property):
            for predicate in (RDFS.domain, RDFS.range):
                value = graph.value(relation, predicate)
                if predicate == RDFS.range and value in (XSD.string, XSD.dateTime):
                    continue
                self.assertIn((value, RDF.type, RDFS.Class), graph)

    def test_incident_requires_real_attributed_evidence_and_operator(self):
        path = HERE / 'shapes.ttl'
        self.assertTrue(path.exists(), 'incident constraints are missing')
        shapes = Graph().parse(path)
        example = '''@prefix a: <urn:artemis:os:> .
            @prefix xsd: <http://www.w3.org/2001/XMLSchema#> .
            a:sample a a:Observation; a:about a:desktop; a:origin "measured";
                a:source "local"; a:at "2026-01-01T10:00:00Z"^^xsd:dateTime .
            a:desktop a a:Asset . a:user a a:Operator .
            a:report a a:Incident; a:evidence a:sample; a:confirmedBy a:user .'''
        for old, new, expected in [('', '', True), ('measured', 'simulated', False),
                                    ('a:Operator', 'a:Model', False), ('Z"', '"', False),
                                    ('a:Operator', 'a:Operator, a:Model', False),
                                    ('a:source "local";', '', False), ('a:evidence a:sample;', '', False)]:
            with self.subTest(change=old):
                data = Graph().parse(data=example.replace(old, new), format='turtle')
                valid, _, report = validate(data, shacl_graph=shapes, inference='none')
                self.assertEqual(valid, expected, report)

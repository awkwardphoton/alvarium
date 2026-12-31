import importlib.util
from pathlib import Path
import unittest
spec=importlib.util.spec_from_file_location('artist_images',Path(__file__).parents[2]/'modules/music/artist_images.py')
artist_images=importlib.util.module_from_spec(spec);spec.loader.exec_module(artist_images)

class ArtistImageTests(unittest.TestCase):
    def test_resolves_and_keeps_credits(self):
        responses=[{'artists':[{'id':'example','name':'Example','score':100}]},
            {'relations':[{'type':'wikidata','url':{'resource':'https://www.wikidata.org/wiki/Q1'}}]},
            {'entities':{'Q1':{'claims':{'P18':[{'mainsnak':{'datavalue':{'value':'Example.jpg'}}}]}}}},
            {'query':{'pages':[{'imageinfo':[{'thumburl':'https://upload.wikimedia.org/example.jpg','descriptionurl':'https://commons.wikimedia.org/wiki/File:Example.jpg','extmetadata':{'Artist':{'value':'<b>Photographer</b>'},'LicenseShortName':{'value':'CC BY-SA 4.0'}}}]}]}}]
        result=artist_images.resolve_artist('Example',lambda url:responses.pop(0))
        self.assertEqual(result['credit'],'Photographer')
        self.assertEqual(result['license'],'CC BY-SA 4.0')
        self.assertEqual(len(responses),0)
    def test_ambiguous_names_are_not_guessed(self):
        result=artist_images.resolve_artist('Example',lambda url:{'artists':[{'id':'a','name':'Example','score':100},{'id':'b','name':'Example','score':100}]})
        self.assertEqual(result,{})
    def test_missing_image_falls_back(self):
        responses=[{'artists':[{'id':'example','name':'Example','score':100}]},{'relations':[]}]
        self.assertEqual(artist_images.resolve_artist('Example',lambda url:responses.pop(0)),{})
    def test_lower_confidence_is_not_guessed(self):
        self.assertEqual(artist_images.resolve_artist('Example',lambda url:{'artists':[{'id':'a','name':'Example','score':70}]}),{})

if __name__=='__main__':unittest.main()

sudo apt update && 
sudo apt install libpipewire-0.3-dev libportaudio-ocaml-dev  libalsa-ocaml-dev libpulse-ocaml-dev flex gettext bison libportmidi-dev libjack-jackd2-dev  git build-essential curl  wget 

#sudo rm -r csound
git clone   https://github.com/csound/csound  
cd csound
git fetch --tags
git checkout tags/release

mkdir Compis
cd Compis
cmake ../
cmake --build .
sudo rm -r /opt/csound
sudo cmake --install . --prefix /opt/csound

for file in /opt/csound/bin/* ;do sudo  rm   /usr/bin/"${file##*/}" ; done
sudo ln -s /opt/csound/bin/* /usr/bin	
sudo ldconfig
cd ..	
sudo rm -r Compis

sudo apt autoremove


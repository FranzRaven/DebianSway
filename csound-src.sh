sudo apt update &&
sudo apt install libpipewire-0.3-dev libportaudio-ocaml-dev  libalsa-ocaml-dev libpulse-ocaml-dev flex gettext bison libportmidi-dev libjack-jackd2-dev  git build-essential curl  wget 

git clone   https://github.com/csound/csound  
cd csound
git fetch --tags
git checkout tags/7.0.0

mkdir Compis
cd Compis
cmake ../
cmake --build .
sudo cmake --install . --prefix /opt/csound-7

sudo ln -s /opt/csound-7/bin/* /usr/bin	
sudo ldconfig
cd ..	
sudo rm -r Compis 

